`timescale 1ns/1ps

module tb_audioguard;
    logic clk = 1'b0;
    logic rst_n = 1'b0;
    logic cfg_we = 1'b0;
    logic [3:0] cfg_addr = 4'h0;
    logic [7:0] cfg_wdata = 8'h00;
    logic [7:0] cfg_rdata;
    logic sample_valid = 1'b0;
    logic signed [11:0] audio_sample = 12'sd0;
    logic analog_clip = 1'b0;
    logic analog_fault = 1'b0;
    logic [2:0] pga_gain;
    logic mute_n, hpf_enable, lpf_enable, limiter_enable, irq;

    integer i;
    logic [7:0] readback;
    logic [2:0] gain_before_loud;

    always #5 clk = ~clk;

    audioguard_top dut (
        .clk(clk), .rst_n(rst_n),
        .cfg_we(cfg_we), .cfg_addr(cfg_addr), .cfg_wdata(cfg_wdata), .cfg_rdata(cfg_rdata),
        .sample_valid(sample_valid), .audio_sample(audio_sample),
        .analog_clip(analog_clip), .analog_fault(analog_fault),
        .pga_gain(pga_gain), .mute_n(mute_n), .hpf_enable(hpf_enable),
        .lpf_enable(lpf_enable), .limiter_enable(limiter_enable), .irq(irq)
    );

    task automatic write_reg(input logic [3:0] addr, input logic [7:0] data);
        begin
            @(negedge clk);
            cfg_addr = addr;
            cfg_wdata = data;
            cfg_we = 1'b1;
            @(negedge clk);
            cfg_we = 1'b0;
        end
    endtask

    task automatic send_sample(input logic signed [11:0] value);
        begin
            @(negedge clk);
            audio_sample = value;
            sample_valid = 1'b1;
            @(negedge clk);
            sample_valid = 1'b0;
        end
    endtask

    task automatic read_reg(input logic [3:0] addr, output logic [7:0] data);
        begin
            @(negedge clk);
            cfg_addr = addr;
            #1 data = cfg_rdata;
        end
    endtask

    initial begin
        $dumpfile("audioguard.vcd");
        $dumpvars(0, tb_audioguard);

        repeat (5) @(negedge clk);
        rst_n = 1'b1;
        repeat (3) @(negedge clk);

        if (!hpf_enable || !lpf_enable || !limiter_enable || !mute_n)
            $fatal(1, "Reset configuration outputs are incorrect");

        // Quiet samples should make the AGC increase gain toward code 7.
        for (i = 0; i < 600; i = i + 1)
            send_sample(12'sd128); // magnitude level = 8, below the low threshold.

        if (pga_gain !== 3'd7)
            $fatal(1, "AGC did not increase gain during quiet input; gain=%0d", pga_gain);

        gain_before_loud = pga_gain;

        // Loud full-scale negative samples exercise absolute-value handling and clipping.
        for (i = 0; i < 250; i = i + 1)
            send_sample(12'sh800); // 12-bit two's-complement -2048.

        if (pga_gain >= gain_before_loud)
            $fatal(1, "AGC did not reduce gain during loud input; gain=%0d", pga_gain);

        if (pga_gain !== 3'd0)
            $fatal(1, "AGC did not reach minimum gain after prolonged full-scale input; gain=%0d", pga_gain);

        read_reg(4'hB, readback);
        if (readback == 8'd0)
            $fatal(1, "Digital clip counter did not increment");

        if (!irq)
            $fatal(1, "IRQ should assert after clipping");

        // Inject an analog fault and allow the synchronizer/latch to capture it.
        @(negedge clk); analog_fault = 1'b1;
        repeat (4) @(negedge clk);
        analog_fault = 1'b0;
        repeat (3) @(negedge clk);
        if (!irq)
            $fatal(1, "IRQ should remain asserted for a latched analog fault/clip");

        // Clear sticky status and clip counter while preserving the enabled controls.
        write_reg(4'h0, 8'h7D);
        repeat (2) @(negedge clk);
        read_reg(4'hA, readback);
        if (readback[1:0] != 2'b00)
            $fatal(1, "Sticky status did not clear; status=%h", readback);

        // Disable AGC and verify manual gain, mute and filter control bits.
        write_reg(4'h1, 8'h05);
        write_reg(4'h0, 8'h3E); // AGC off, mute on, HPF/LPF/limiter/IRQ enabled.
        #1;
        if (pga_gain !== 3'd5)
            $fatal(1, "Manual gain path failed; gain=%0d", pga_gain);
        if (mute_n !== 1'b0 || !hpf_enable || !lpf_enable || !limiter_enable)
            $fatal(1, "Analog control outputs did not follow the control register");

        $display("PASS: AudioGuard RTL tests completed successfully.");
        $finish;
    end
endmodule
