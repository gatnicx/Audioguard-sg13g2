module audioguard_chip (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        cfg_we,
    input  wire [3:0]  cfg_addr,
    input  wire [7:0]  cfg_wdata,

    input  wire        sample_valid,
    input  wire [11:0] audio_sample,
    input  wire        analog_clip,
    input  wire        analog_fault,

    output wire [7:0]  cfg_rdata,

    output wire [2:0]  pga_gain,
    output wire        mute_n,
    output wire        hpf_enable,
    output wire        lpf_enable,
    output wire        limiter_enable,
    output wire        irq
);



    // =========================================================
    // Internal core-side signals
    // =========================================================

    wire        core_clk;
    wire        core_rst_n;
    wire        core_reset_n_sync;

    (* ASYNC_REG = "TRUE" *) logic [1:0] reset_sync_ff;
    wire        core_cfg_we;
    wire [3:0]  core_cfg_addr;
    wire [7:0]  core_cfg_wdata;

    wire        core_sample_valid;
    wire [11:0] core_audio_sample;
    wire        core_analog_clip;
    wire        core_analog_fault;

    wire [7:0]  core_cfg_rdata;
    wire [2:0]  core_pga_gain;
    wire        core_mute_n;
    wire        core_hpf_enable;
    wire        core_lpf_enable;
    wire        core_limiter_enable;
    wire        core_irq;

    // =========================================================
    // NORTH SIDE - Host/configuration input pads
    // =========================================================

    sg13g2_IOPadIn sg13g2_IOPad_clk (
        .p2c (core_clk),
        .pad (clk)
    );

    sg13g2_IOPadIn sg13g2_IOPad_rst_n (
        .p2c (core_rst_n),
        .pad (rst_n)
    );

    // =========================================================
    // Asynchronous assertion, synchronous reset deassertion
    // =========================================================

    always_ff @(posedge core_clk or negedge core_rst_n) begin
        if (!core_rst_n)
            reset_sync_ff <= 2'b00;
        else
            reset_sync_ff <= {reset_sync_ff[0], 1'b1};
    end

    assign core_reset_n_sync = reset_sync_ff[1];

    sg13g2_IOPadIn sg13g2_IOPad_cfg_we (
        .p2c (core_cfg_we),
        .pad (cfg_we)
    );

    sg13g2_IOPadIn sg13g2_IOPad_cfg_addr_0 (
        .p2c (core_cfg_addr[0]),
        .pad (cfg_addr[0])
    );

    sg13g2_IOPadIn sg13g2_IOPad_cfg_addr_1 (
        .p2c (core_cfg_addr[1]),
        .pad (cfg_addr[1])
    );

    sg13g2_IOPadIn sg13g2_IOPad_cfg_addr_2 (
        .p2c (core_cfg_addr[2]),
        .pad (cfg_addr[2])
    );

    sg13g2_IOPadIn sg13g2_IOPad_cfg_addr_3 (
        .p2c (core_cfg_addr[3]),
        .pad (cfg_addr[3])
    );

    sg13g2_IOPadIn sg13g2_IOPad_cfg_wdata_0 (
        .p2c (core_cfg_wdata[0]),
        .pad (cfg_wdata[0])
    );

    sg13g2_IOPadIn sg13g2_IOPad_cfg_wdata_1 (
        .p2c (core_cfg_wdata[1]),
        .pad (cfg_wdata[1])
    );

    sg13g2_IOPadIn sg13g2_IOPad_cfg_wdata_2 (
        .p2c (core_cfg_wdata[2]),
        .pad (cfg_wdata[2])
    );

    sg13g2_IOPadIn sg13g2_IOPad_cfg_wdata_3 (
        .p2c (core_cfg_wdata[3]),
        .pad (cfg_wdata[3])
    );

    sg13g2_IOPadIn sg13g2_IOPad_cfg_wdata_4 (
        .p2c (core_cfg_wdata[4]),
        .pad (cfg_wdata[4])
    );

    sg13g2_IOPadIn sg13g2_IOPad_cfg_wdata_5 (
        .p2c (core_cfg_wdata[5]),
        .pad (cfg_wdata[5])
    );

    sg13g2_IOPadIn sg13g2_IOPad_cfg_wdata_6 (
        .p2c (core_cfg_wdata[6]),
        .pad (cfg_wdata[6])
    );

    sg13g2_IOPadIn sg13g2_IOPad_cfg_wdata_7 (
        .p2c (core_cfg_wdata[7]),
        .pad (cfg_wdata[7])
    );

    // =========================================================
    // SOUTH SIDE - Host readback + interrupt output pads
    // =========================================================

    sg13g2_IOPadOut4mA sg13g2_IOPad_cfg_rdata_0 (
        .c2p (core_cfg_rdata[0]),
        .pad (cfg_rdata[0])
    );

    sg13g2_IOPadOut4mA sg13g2_IOPad_cfg_rdata_1 (
        .c2p (core_cfg_rdata[1]),
        .pad (cfg_rdata[1])
    );

    sg13g2_IOPadOut4mA sg13g2_IOPad_cfg_rdata_2 (
        .c2p (core_cfg_rdata[2]),
        .pad (cfg_rdata[2])
    );

    sg13g2_IOPadOut4mA sg13g2_IOPad_cfg_rdata_3 (
        .c2p (core_cfg_rdata[3]),
        .pad (cfg_rdata[3])
    );

    sg13g2_IOPadOut4mA sg13g2_IOPad_cfg_rdata_4 (
        .c2p (core_cfg_rdata[4]),
        .pad (cfg_rdata[4])
    );

    sg13g2_IOPadOut4mA sg13g2_IOPad_cfg_rdata_5 (
        .c2p (core_cfg_rdata[5]),
        .pad (cfg_rdata[5])
    );

    sg13g2_IOPadOut4mA sg13g2_IOPad_cfg_rdata_6 (
        .c2p (core_cfg_rdata[6]),
        .pad (cfg_rdata[6])
    );

    sg13g2_IOPadOut4mA sg13g2_IOPad_cfg_rdata_7 (
        .c2p (core_cfg_rdata[7]),
        .pad (cfg_rdata[7])
    );

    sg13g2_IOPadOut4mA sg13g2_IOPad_irq (
        .c2p (core_irq),
        .pad (irq)
    );

    // =========================================================
    // WEST SIDE - Audio/monitoring inputs
    // =========================================================

    sg13g2_IOPadIn sg13g2_IOPad_sample_valid (
        .p2c (core_sample_valid),
        .pad (sample_valid)
    );

    sg13g2_IOPadIn sg13g2_IOPad_audio_sample_0 (
        .p2c (core_audio_sample[0]),
        .pad (audio_sample[0])
    );

    sg13g2_IOPadIn sg13g2_IOPad_audio_sample_1 (
        .p2c (core_audio_sample[1]),
        .pad (audio_sample[1])
    );

    sg13g2_IOPadIn sg13g2_IOPad_audio_sample_2 (
        .p2c (core_audio_sample[2]),
        .pad (audio_sample[2])
    );

    sg13g2_IOPadIn sg13g2_IOPad_audio_sample_3 (
        .p2c (core_audio_sample[3]),
        .pad (audio_sample[3])
    );

    sg13g2_IOPadIn sg13g2_IOPad_audio_sample_4 (
        .p2c (core_audio_sample[4]),
        .pad (audio_sample[4])
    );

    sg13g2_IOPadIn sg13g2_IOPad_audio_sample_5 (
        .p2c (core_audio_sample[5]),
        .pad (audio_sample[5])
    );

    sg13g2_IOPadIn sg13g2_IOPad_audio_sample_6 (
        .p2c (core_audio_sample[6]),
        .pad (audio_sample[6])
    );

    sg13g2_IOPadIn sg13g2_IOPad_audio_sample_7 (
        .p2c (core_audio_sample[7]),
        .pad (audio_sample[7])
    );

    sg13g2_IOPadIn sg13g2_IOPad_audio_sample_8 (
        .p2c (core_audio_sample[8]),
        .pad (audio_sample[8])
    );

    sg13g2_IOPadIn sg13g2_IOPad_audio_sample_9 (
        .p2c (core_audio_sample[9]),
        .pad (audio_sample[9])
    );

    sg13g2_IOPadIn sg13g2_IOPad_audio_sample_10 (
        .p2c (core_audio_sample[10]),
        .pad (audio_sample[10])
    );

    sg13g2_IOPadIn sg13g2_IOPad_audio_sample_11 (
        .p2c (core_audio_sample[11]),
        .pad (audio_sample[11])
    );

    sg13g2_IOPadIn sg13g2_IOPad_analog_clip (
        .p2c (core_analog_clip),
        .pad (analog_clip)
    );

    sg13g2_IOPadIn sg13g2_IOPad_analog_fault (
        .p2c (core_analog_fault),
        .pad (analog_fault)
    );

    // =========================================================
    // EAST SIDE - Analog-control outputs
    // =========================================================

    sg13g2_IOPadOut4mA sg13g2_IOPad_pga_gain_0 (
        .c2p (core_pga_gain[0]),
        .pad (pga_gain[0])
    );

    sg13g2_IOPadOut4mA sg13g2_IOPad_pga_gain_1 (
        .c2p (core_pga_gain[1]),
        .pad (pga_gain[1])
    );

    sg13g2_IOPadOut4mA sg13g2_IOPad_pga_gain_2 (
        .c2p (core_pga_gain[2]),
        .pad (pga_gain[2])
    );

    sg13g2_IOPadOut4mA sg13g2_IOPad_mute_n (
        .c2p (core_mute_n),
        .pad (mute_n)
    );

    sg13g2_IOPadOut4mA sg13g2_IOPad_hpf_enable (
        .c2p (core_hpf_enable),
        .pad (hpf_enable)
    );

    sg13g2_IOPadOut4mA sg13g2_IOPad_lpf_enable (
        .c2p (core_lpf_enable),
        .pad (lpf_enable)
    );

    sg13g2_IOPadOut4mA sg13g2_IOPad_limiter_enable (
        .c2p (core_limiter_enable),
        .pad (limiter_enable)
    );

    // =========================================================
    // Power / ground pads
    // =========================================================

    (* keep *)
    sg13g2_IOPadVdd sg13g2_IOPadVdd_inst ();

    (* keep *)
    sg13g2_IOPadVss sg13g2_IOPadVss_inst ();

    (* keep *)
    sg13g2_IOPadIOVdd sg13g2_IOPadIOVdd_inst ();

    (* keep *)
    sg13g2_IOPadIOVss sg13g2_IOPadIOVss_inst ();

    // =========================================================
    // AudioGuard V2 verified core
    // =========================================================

    audioguard_top u_audioguard_core (
        .clk            (core_clk),
        .rst_n          (core_reset_n_sync),
        .cfg_we         (core_cfg_we),
        .cfg_addr       (core_cfg_addr),
        .cfg_wdata      (core_cfg_wdata),
        .cfg_rdata      (core_cfg_rdata),
        .sample_valid   (core_sample_valid),
        .audio_sample   (core_audio_sample),
        .analog_clip    (core_analog_clip),
        .analog_fault   (core_analog_fault),
        .pga_gain       (core_pga_gain),
        .mute_n         (core_mute_n),
        .hpf_enable     (core_hpf_enable),
        .lpf_enable     (core_lpf_enable),
        .limiter_enable (core_limiter_enable),
        .irq            (core_irq)
    );

endmodule
