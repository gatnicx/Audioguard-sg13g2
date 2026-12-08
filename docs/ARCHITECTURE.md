# AUDIOGUARD digital architecture

## Data and control path

`audioguard_top` supervises an external or separately hardened analog front-end. It consumes a signed 12-bit PCM sample only when `sample_valid` is asserted. The unsigned magnitude is computed in 12 bits, including magnitude 2048 for input -2048. `sample_level = magnitude[11:4]` gives 0–128.

On each valid sample the envelope updates using `E_next = E - (E >> 3) + (level >> 3)` (integer truncation). Peak level updates immediately on a larger/equal sample; otherwise it decays by one on the 256-valid-sample counter boundary if nonzero. Sample and clip counters saturate at 65535. Digital clip events require a valid sample and level at least the configured threshold; an analog clip rising edge is ORed with that condition, so simultaneous events increment once. Analog fault is sticky after synchronization.

AGC uses the prior registered envelope. Above the high threshold it reduces gain one code per eight qualifying valid samples; below the low threshold it increases gain per configured release interval (default 64, zero writes clamped to one). In the deadband both counters clear. Gain saturates at 0 and 7. Manual mode selects the manual gain register; the code-to-dB mapping belongs to the external analog PGA.

## Register map

| Address | Name | Access | Reset-init value | Description |
|---|---|---|---|---|
| 0x0 | CONTROL | R/W, bit 6 W1C command | 0x3D | bit 0 AGC; 1 mute; 2 HPF; 3 LPF; 4 limiter; 5 IRQ enable; 6 clear sticky status and clip counter; 7 ignored |
| 0x1 | MANUAL_GAIN | R/W | 4 | bits 2:0 |
| 0x2 | HIGH_LEVEL_THRESHOLD | R/W | 104 | AGC attack threshold |
| 0x3 | LOW_LEVEL_THRESHOLD | R/W | 72 | AGC release threshold |
| 0x4 | DIGITAL_CLIP_THRESHOLD | R/W | 120 | digital clip level threshold |
| 0x5 | AGC_RELEASE_DIVIDER | R/W | 64 | release interval; zero write becomes one |
| 0x6–0x7 | Reserved | — | 0 | reads zero, writes ignored |
| 0x8 | PEAK_LEVEL | R | 0 | peak telemetry |
| 0x9 | ENVELOPE_LEVEL | R | 0 | envelope telemetry |
| 0xA | STATUS | R | 0 | bit 0 sticky clip, 1 sticky fault, 2 synchronized clip, 3 synchronized fault |
| 0xB | CLIP_COUNT_LO | R | 0 | count bits 7:0 |
| 0xC | CLIP_COUNT_HI | R | 0 | count bits 15:8 |
| 0xD | ACTIVE_PGA_GAIN | R | 4 | selected gain bits 2:0 |
| 0xE | SAMPLE_COUNT_LO | R | 0 | count bits 7:0 |
| 0xF | SAMPLE_COUNT_HI | R | 0 | count bits 15:8 |

All asynchronous reset values are zero; defaults above are loaded on the first core clock after reset release. The synchronized status bits can reflect external inputs during initialization. CONTROL writes replace bits 5:0; bit 6 is a command, not stored. Concurrent clip/fault events take priority over earlier clear assignments in the sequential block. The clip counter also uses its old value for a simultaneous increment. This corner case is not separately covered in the supplied testbench. IRQ is the enabled OR of sticky fault and clip. `mute_n` is active low.

The 16-bit counters have independent byte readback, not an atomic snapshot interface. The host should account for possible changes between reads.

## Full-chip wrapper

| RTL pad grouping (comments, not a measured placement map) | Signals | Count |
|---|---|---:|
| North | clk, rst_n, cfg_we, cfg_addr[3:0], cfg_wdata[7:0] | 15 inputs |
| West | sample_valid, audio_sample[11:0], analog_clip, analog_fault | 15 inputs |
| South | cfg_rdata[7:0], irq | 9 outputs |
| East | pga_gain[2:0], mute_n, hpf_enable, lpf_enable, limiter_enable | 7 outputs |
| Supply pads | VDD, VSS, IOVDD, IOVSS | 4 supply connections |

The wrapper has 46 signal connections plus four physical supply connections. Two reset synchronizer flip-flops provide asynchronous assertion and synchronous deassertion; the core has two-flop synchronizers for analog status. The actual placement is governed by the historical full-chip flow, not just RTL comments. Neither analog circuitry nor ADC/DAC is implemented by this RTL.

## Verification scope

The testbench instantiates the core and checks reset defaults, gain increase/decrease and endpoint saturation, clipping of -2048, IRQ assertion, sticky status clear and manual controls. It injects a fault while IRQ is already active. Independent fault-only IRQ testing, analog clip edge testing, saturation of telemetry counters, simultaneous W1C/event behavior, reset wrapper simulation and exhaustive CDC/functional coverage are not established by this testbench.
