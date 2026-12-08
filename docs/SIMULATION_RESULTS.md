# Functional simulation and waveform analysis

[Project overview](../README.md) · [Architecture and register map](ARCHITECTURE.md)

## 1. Environment and scope

The directed SystemVerilog testbench `tb_audioguard` instantiates `audioguard_top`, not the I/O-pad wrapper. Icarus Verilog executes the RTL at a 100 MHz clock; the VCD records 17.261 µs of simulation. Five plots are derived from recorded transitions, and the GTKWave view is an actual native screenshot (window title cropped for privacy). These are functional RTL waveforms, not analog waveforms, SDF timing simulation or silicon measurements.

## 2. Complete simulation

![Complete functional simulation](../showcase/simulation/01_complete_simulation.png)

The sequence starts with initialization, applies 600 quiet samples of +128 followed by 250 full-scale negative samples of −2048, then exercises fault injection, status clearing and host control. The digital input level is magnitude divided by 16 with truncation. Peak and envelope telemetry respond to the input level; the gain code is restricted to 0–7.

## 3. AGC release: quiet audio

![AGC release](../showcase/simulation/02_agc_release.png)

For +128 PCM the level is 8. The envelope stays below the default low threshold of 72. The release counter cycles through the default 64-valid-sample interval and gain increases from the initialization code 4 to the upper limit 7. The plotted window ends at the transition to loud input. The counter can continue cycling at saturation; the code remains clamped. The duration between gain changes depends on sample-valid cadence, not just the clock frequency.

## 4. AGC attack: loud audio

![AGC attack](../showcase/simulation/03_agc_attack.png)

The signed PCM transition to −2048 yields magnitude 2048 and level 128. The envelope rises toward the high-level region. Above the default high threshold 104, the 3-bit attack counter advances on qualifying valid samples and reduces gain every eight such samples. Gain steps down from 7 to 0. The digital clip threshold is 120, so the clip counter increases during the loud stimulus. The plot shows a digital control response, not a closed-loop analog amplifier gain measurement.

## 5. Clipping, fault and interrupt

![Clip counter, fault and interrupt](../showcase/simulation/04_clip_fault_irq.png)

The clip sticky flag and IRQ are already asserted when the short analog-fault pulse is applied. The fault sticky flag asserts after synchronization, persists after the external pulse ends and clears during the host status-clear operation. The clip count and IRQ also clear. This demonstrates fault latching and combined-status clearing, not a separately qualified fault-only IRQ event. The testbench does not establish simultaneous clear/event corner-case coverage or counter saturation coverage.

## 6. Configuration and manual controls

![Host register interface](../showcase/simulation/05_register_interface.png)

The host interface uses a 4-bit address, 8-bit data, synchronous writes and combinational reads. The waveform shows the late test sequence for clearing status and selecting manual gain. The selected gain reaches 5; `mute_n` is active low and asserts when driven to zero. The complete address map and initialization values are in [ARCHITECTURE.md](ARCHITECTURE.md).

## 7. Native GTKWave view

![GTKWave functional waveform overview](../showcase/simulation/06_gtkwave_overview.png)

The portable [GTKWave save file](../showcase/simulation/audioguard.gtkw) retains the original signal selection and trace formatting. The Python plots provide more legible detail for individual scenarios.

## 8. Reproduce the directed simulation

From the repository root with Icarus Verilog and GTKWave installed:

```bash
bash scripts/run_sim.sh
gtkwave build/audioguard.vcd showcase/simulation/audioguard.gtkw
```

Expected terminal message: `PASS: AudioGuard RTL tests completed successfully.` Generated VCD and VVP files are not tracked. The saved plots document the reviewed run; recreating the VCD does not automatically recreate the PNGs.

## 9. Verification scope and follow-up work

| Covered by directed evidence | Not established by this run |
|---|---|
| Gain increase/decrease and endpoint clamps | Exhaustive functional coverage |
| Clip detection, combined IRQ and status clear | Isolated fault-only IRQ and analog clip edge coverage |
| Manual gain and output controls | Full wrapper and pad timing simulation |
| Envelope/peak response in the stimulus | Analog circuit behavior, CDC signoff and saturation of telemetry counters |

The physical timing and formal manufacturing results are separate; see [RELEASE_STATUS.md](RELEASE_STATUS.md).
