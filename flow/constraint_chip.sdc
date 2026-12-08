current_design audioguard_chip

set clk_period 10.0
create_clock -name core_clock -period $clk_period [get_ports clk]
set_clock_uncertainty 0.20 [get_clocks core_clock]

# Synchronous input timing assumptions. rst_n is asynchronous and false-pathed.
set_input_delay 2.0 -clock core_clock [get_ports {cfg_we cfg_addr[*] cfg_wdata[*] sample_valid audio_sample[*] analog_clip analog_fault}]
set_output_delay 2.0 -clock core_clock [get_ports {cfg_rdata[*] pga_gain[*] mute_n hpf_enable lpf_enable limiter_enable irq}]
set_input_transition 0.10 [get_ports {cfg_we cfg_addr[*] cfg_wdata[*] sample_valid audio_sample[*] analog_clip analog_fault}]
set_load 0.05 [get_ports {cfg_rdata[*] pga_gain[*] mute_n hpf_enable lpf_enable limiter_enable irq}]
set_false_path -from [get_ports rst_n]
