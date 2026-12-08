// AURALIS / AudioGuard: Adaptive Audio Front-End Controller
// Digital supervisor for an external or separately hardened analog audio front-end.
// Target platform: IHP SG13G2 (130 nm BiCMOS), digital core via OpenROAD.

module audioguard_top (
    input  logic              clk,
    input  logic              rst_n,

    // Simple synchronous configuration/status bus (one-cycle write, combinational read).
    input  logic              cfg_we,
    input  logic [3:0]        cfg_addr,
    input  logic [7:0]        cfg_wdata,
    output logic [7:0]        cfg_rdata,

    // 12-bit signed PCM sample stream from an external codec or an ADC macro.
    input  logic              sample_valid,
    input  logic signed [11:0] audio_sample,

    // Asynchronous or external analog status indications; synchronized internally.
    input  logic              analog_clip,
    input  logic              analog_fault,

    // Controls to the analog PGA/filter/mute/limiter macro.
    output logic [2:0]        pga_gain,
    output logic              mute_n,
    output logic              hpf_enable,
    output logic              lpf_enable,
    output logic              limiter_enable,
    output logic              irq
);

    // Configuration registers.
    logic [7:0] control_reg;
    logic [2:0] manual_gain_reg;
    logic [7:0] threshold_high_reg;
    logic [7:0] threshold_low_reg;
    logic [7:0] clip_threshold_reg;
    logic [7:0] release_divider_reg;

    // Monitoring and AGC state.
    logic [2:0] agc_gain_reg;
    logic [7:0] envelope_reg;
    logic [7:0] peak_reg;
    logic [7:0] peak_decay_count;
    logic [2:0] attack_count;
    logic [7:0] release_count;
    logic [15:0] clip_count;
    logic [15:0] sample_count;
    logic clip_latched;
    logic fault_latched;
    logic init_done;

    // Two-flop synchronizers for external analog status signals.
    logic analog_clip_meta;
    logic analog_clip_sync;
    logic analog_clip_prev;
    logic analog_fault_meta;
    logic analog_fault_sync;

    logic [11:0] magnitude;
    logic [7:0] sample_level;
    logic analog_clip_rise;
    logic digital_clip_event;
    logic clip_event;

    // Convert a signed two's-complement sample to an unsigned magnitude.
    // The 12-bit representation safely handles -2048 (magnitude = 2048).
    always_comb begin
        if (audio_sample[11])
            magnitude = (~audio_sample) + 12'd1;
        else
            magnitude = audio_sample;
        sample_level = magnitude[11:4]; // 0..128 for a 12-bit signed PCM input.
    end

    assign analog_clip_rise   = analog_clip_sync && !analog_clip_prev;
    assign digital_clip_event = sample_valid && (sample_level >= clip_threshold_reg);
    assign clip_event         = analog_clip_rise || digital_clip_event;

    // Register map:
    // 0x0 CONTROL: [0] AGC, [1] MUTE, [2] HPF, [3] LPF, [4] LIMITER,
    //              [5] IRQ enable, [6] write-one-to-clear sticky status/counter.
    // 0x1 MANUAL_GAIN[2:0]
    // 0x2 HIGH_LEVEL_THRESHOLD
    // 0x3 LOW_LEVEL_THRESHOLD
    // 0x4 DIGITAL_CLIP_THRESHOLD
    // 0x5 AGC_RELEASE_DIVIDER
    // 0x8 PEAK_LEVEL (read-only)
    // 0x9 ENVELOPE_LEVEL (read-only)
    // 0xA STATUS: [0] clip_latched, [1] fault_latched,
    //             [2] analog_clip_sync, [3] analog_fault_sync
    // 0xB CLIP_COUNT[7:0] (read-only)
    // 0xC CLIP_COUNT[15:8] (read-only)
    // 0xD ACTIVE_PGA_GAIN[2:0] (read-only)
    // 0xE SAMPLE_COUNT[7:0] (read-only)
    // 0xF SAMPLE_COUNT[15:8] (read-only)

    always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        // All asynchronous reset values are ZERO so they map
        // cleanly to the SG13G2 low-active-reset DFF cells.
        control_reg          <= 8'h00;
        manual_gain_reg      <= 3'd0;
        threshold_high_reg   <= 8'd0;
        threshold_low_reg    <= 8'd0;
        clip_threshold_reg   <= 8'd0;
        release_divider_reg  <= 8'd0;

        agc_gain_reg         <= 3'd0;
        envelope_reg         <= 8'd0;
        peak_reg             <= 8'd0;
        peak_decay_count     <= 8'd0;
        attack_count         <= 3'd0;
        release_count        <= 8'd0;
        clip_count           <= 16'd0;
        sample_count         <= 16'd0;
        clip_latched         <= 1'b0;
        fault_latched        <= 1'b0;

        analog_clip_meta     <= 1'b0;
        analog_clip_sync     <= 1'b0;
        analog_clip_prev     <= 1'b0;
        analog_fault_meta    <= 1'b0;
        analog_fault_sync    <= 1'b0;

        init_done            <= 1'b0;

    end else begin
        // Synchronize off-core analog status indications.
        analog_clip_meta  <= analog_clip;
        analog_clip_sync  <= analog_clip_meta;
        analog_clip_prev  <= analog_clip_sync;
        analog_fault_meta <= analog_fault;
        analog_fault_sync <= analog_fault_meta;

        // Load AudioGuard operating defaults on the first
        // clock cycle after reset has been released.
        if (!init_done) begin
            control_reg         <= 8'h3D;
            manual_gain_reg     <= 3'd4;
            threshold_high_reg  <= 8'd104;
            threshold_low_reg   <= 8'd72;
            clip_threshold_reg  <= 8'd120;
            release_divider_reg <= 8'd64;

            agc_gain_reg        <= 3'd4;

            init_done           <= 1'b1;

        end else begin

            // Configuration writes.
            if (cfg_we) begin
                case (cfg_addr)
                    4'h0: begin
                        control_reg <= cfg_wdata & 8'h3F;
                        if (cfg_wdata[6]) begin
                            clip_latched  <= 1'b0;
                            fault_latched <= 1'b0;
                            clip_count    <= 16'd0;
                        end
                    end

                    4'h1: manual_gain_reg     <= cfg_wdata[2:0];
                    4'h2: threshold_high_reg  <= cfg_wdata;
                    4'h3: threshold_low_reg   <= cfg_wdata;
                    4'h4: clip_threshold_reg  <= cfg_wdata;
                    4'h5: release_divider_reg <=
                              (cfg_wdata == 8'd0) ? 8'd1 : cfg_wdata;

                    default: ; // Telemetry addresses are read-only.
                endcase
            end

            // Sample statistics and envelope follower.
            if (sample_valid) begin
                if (sample_count != 16'hFFFF)
                    sample_count <= sample_count + 16'd1;

                // First-order IIR envelope.
                envelope_reg <= envelope_reg
                              - (envelope_reg >> 3)
                              + (sample_level >> 3);

                // Peak hold with slow decay.
                if (sample_level >= peak_reg)
                    peak_reg <= sample_level;
                else if (peak_decay_count == 8'hFF) begin
                    if (peak_reg != 8'd0)
                        peak_reg <= peak_reg - 8'd1;
                end

                if (peak_decay_count == 8'hFF)
                    peak_decay_count <= 8'd0;
                else
                    peak_decay_count <= peak_decay_count + 8'd1;
            end

            // Sticky analog fault indication.
            if (analog_fault_sync)
                fault_latched <= 1'b1;

            // Sticky clipping indication and saturating counter.
            if (clip_event) begin
                clip_latched <= 1'b1;

                if (clip_count != 16'hFFFF)
                    clip_count <= clip_count + 16'd1;
            end

            // Adaptive gain controller.
            if (control_reg[0] && sample_valid) begin

                // Loud audio: reduce gain.
                if (envelope_reg > threshold_high_reg) begin
                    release_count <= 8'd0;

                    if (attack_count == 3'd7) begin
                        attack_count <= 3'd0;

                        if (agc_gain_reg != 3'd0)
                            agc_gain_reg <= agc_gain_reg - 3'd1;

                    end else begin
                        attack_count <= attack_count + 3'd1;
                    end

                // Quiet audio: increase gain.
                end else if (envelope_reg < threshold_low_reg) begin
                    attack_count <= 3'd0;

                    if (release_count >= (release_divider_reg - 8'd1)) begin
                        release_count <= 8'd0;

                        if (agc_gain_reg != 3'd7)
                            agc_gain_reg <= agc_gain_reg + 3'd1;

                    end else begin
                        release_count <= release_count + 8'd1;
                    end

                end else begin
                    attack_count  <= 3'd0;
                    release_count <= 8'd0;
                end
            end
        end
    end
end
    // The analog macro must implement a monotonic 8-step PGA controlled by pga_gain.
    assign pga_gain       = control_reg[0] ? agc_gain_reg : manual_gain_reg;
    assign mute_n         = ~control_reg[1];
    assign hpf_enable     = control_reg[2];
    assign lpf_enable     = control_reg[3];
    assign limiter_enable = control_reg[4];
    assign irq            = control_reg[5] && (clip_latched || fault_latched);

    // Combinational register readback.
    always_comb begin
        cfg_rdata = 8'h00;
        case (cfg_addr)
            4'h0: cfg_rdata = control_reg;
            4'h1: cfg_rdata = {5'b0, manual_gain_reg};
            4'h2: cfg_rdata = threshold_high_reg;
            4'h3: cfg_rdata = threshold_low_reg;
            4'h4: cfg_rdata = clip_threshold_reg;
            4'h5: cfg_rdata = release_divider_reg;
            4'h8: cfg_rdata = peak_reg;
            4'h9: cfg_rdata = envelope_reg;
            4'hA: cfg_rdata = {4'b0, analog_fault_sync, analog_clip_sync,
                               fault_latched, clip_latched};
            4'hB: cfg_rdata = clip_count[7:0];
            4'hC: cfg_rdata = clip_count[15:8];
            4'hD: cfg_rdata = {5'b0, pga_gain};
            4'hE: cfg_rdata = sample_count[7:0];
            4'hF: cfg_rdata = sample_count[15:8];
            default: cfg_rdata = 8'h00;
        endcase
    end

endmodule
