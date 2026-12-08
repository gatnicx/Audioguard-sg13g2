# AUDIOGUARD (AURALIS)

**Adaptive Audio Front-End Controller | RTL-to-GDSII ASIC Physical Design | IHP SG13G2 (130 nm)**

A SystemVerilog digital audio supervisor implemented as a full-chip ASIC engineering candidate with an SG13G2 I/O pad ring. The controller monitors signed PCM samples, estimates signal level, adjusts external programmable gain, and reports clipping and analog faults. The project demonstrates RTL verification, physical implementation, post-route hold ECO, and detailed physical/electrical verification diagnostics.

> **Engineering portfolio release, not a tapeout release.** Routed-database setup and hold checks pass at 100 MHz for the two tested library corners. Formal full-chip LVS and manufacturing DRC remain FAIL. The latest GDS has not undergone qualified fill-aware timing extraction. See [release status](docs/RELEASE_STATUS.md).

![Full-chip GDSII candidate in KLayout](showcase/layout/01_fullchip_gds.png)

*Actual density-filled, PolyRes-restored layout candidate; 2,000 × 2,000 µm bounding box.*

## 1. Design overview

| Item | Value |
|---|---|
| Technology | IHP SG13G2, 130 nm BiCMOS |
| RTL / testbench | SystemVerilog |
| Digital core / chip wrapper | `audioguard_top` / `audioguard_chip` |
| Clock target | 100 MHz (10 ns) |
| PCM input | Signed 12-bit, synchronous sample-valid |
| Host interface | 4-bit address, 8-bit data, synchronous writes / combinational reads |
| Gain output | 3-bit PGA code |
| Physical external connections | 30 inputs, 16 outputs, 4 supplies |
| Layout bounding box | 2 × 2 mm (4 mm²) |
| Physical database instances / nets | 10,795 / 1,269 |

## 2. Functional architecture

```mermaid
flowchart TD
    PCM[12-bit PCM and sample_valid] --> MAG[Absolute magnitude and level]
    MAG --> ENV[Peak and IIR envelope]
    ENV --> AGC[Attack / release AGC]
    MAG --> CLIP[Digital clipping detection]
    STATUS[External analog clip and fault] --> SYNC[Two-flop status synchronizers]
    SYNC --> CLIP
    SYNC --> FAULT[Sticky fault]
    CLIP --> IRQ[Sticky clip / fault and IRQ]
    FAULT --> IRQ
    HOST[Host register bus] --> CFG[Configuration registers]
    CFG --> AGC
    CFG --> CLIP
    CFG --> OUT[Gain selection and analog control outputs]
    AGC --> OUT
    CFG --> IRQ
    ENV --> RB[Telemetry readback]
    IRQ --> RB
    OUT --> RB
```

The full-chip wrapper uses 30 `sg13g2_IOPadIn` cells, 16 `sg13g2_IOPadOut4mA` cells, four supply pads and a two-flop reset synchronizer. The analog front-end itself is outside the implemented design: gain, mute, HPF, LPF and limiter outputs are control signals, not implemented analog signal-processing circuits.

See [architecture and register map](docs/ARCHITECTURE.md).

## 3. Functional verification

The self-checking core testbench drives 600 quiet samples (+128) and 250 full-scale negative samples (-2048), checks gain saturation at both ends, checks clipping/IRQ and sticky status clearing, and verifies manual gain and control outputs. It also injects an analog fault. The IRQ is already asserted by the prior clip test, so this is not an isolated fault-only verification. The pad wrapper is not the DUT in this testbench.

Run with Icarus Verilog (`iverilog`, `vvp`):

```bash
bash scripts/run_sim.sh
```

Expected success message: `PASS: AudioGuard RTL tests completed successfully.` The VCD is saved in `build/audioguard.vcd` for GTKWave. This is directed core verification, not exhaustive coverage or gate-level simulation.

### Simulation evidence

![Complete directed RTL simulation](showcase/simulation/01_complete_simulation.png)

| AGC release: quiet input | AGC attack: loud input |
|---|---|
| ![Gain increases from 4 to 7](showcase/simulation/02_agc_release.png) | ![Gain decreases from 7 to 0](showcase/simulation/03_agc_attack.png) |

The recorded simulation ends at 17.261 µs. The gain is a digital PGA control code, not a measured analog gain. The analog fault pulse sets the fault latch while clip IRQ is already active. The configuration sequence clears sticky flags and selects manual gain 5 with active-low mute asserted. See [simulation results and GTKWave reproduction](docs/SIMULATION_RESULTS.md).

## 4. Physical design methodology

The historical full-chip flow uses synthesis, floorplanning, power planning, placement, CTS, global/detailed routing, post-route hold ECO, filler restoration and subsequent GDS-level process-density fill and PolyRes marker restoration. The OpenROAD visualizations below use actual stage databases; the KLayout image above uses the later GDS candidate.

| Floorplan | Power planning |
|---|---|
| ![Floorplan](showcase/physical_design/01_floorplan.png) | ![Power planning](showcase/physical_design/02_power_plan.png) |
| **Placement** | **CTS stage** |
| ![Placement](showcase/physical_design/03_placement.png) | ![CTS stage](showcase/physical_design/04_cts.png) |
| **Routing** | **Post-ECO implementation** |
| ![Routing](showcase/physical_design/05_routing.png) | ![Post-ECO](showcase/physical_design/06_final_eco.png) |

The CTS-stage image is a layout view, not a clock-tree-only plot. See [physical implementation details](docs/PHYSICAL_DESIGN.md) and [ECO methodology](docs/ECO_METHODOLOGY.md).

### 4.1 Full-chip 3D CAD visualization

![Combined full-die GDS-derived scene](showcase/3d_cad/06_fullchip_combined.png)

*Combined nine-component model; the presentation render uses 10× vertical exaggeration, with unchanged lateral dimensions. Contacts and vias are omitted from this lightweight scene.*

| Core-region detail | Peripheral pad-region detail |
|---|---|
| ![Core tile with selected interconnect stack](showcase/3d_cad/04_core_detail.png) | ![Peripheral tile with pad structures](showcase/3d_cad/05_io_pad_detail.png) |

*Regional Blender renders use the nominal extrusion scale. Geometry is derived from the actual GDS, not a conceptual chip drawing.*

The local 17-component tiled archive covers the full 2 × 2 mm die: 256 spatial tiles, 2,882 nonempty mesh batches, 56,257,560 vertices and 84,386,284 triangles. Its detailed arrays occupy 1.5732 GiB. The separate interactive overview uses nine components and 3,145,612 triangles. OpenSCAD models provide complementary full-die upper-metal and local core views. See [all eight CAD images, layer stack and reproduction workflow](docs/3D_VISUALIZATION.md). The local models are not manufacturing, thermal or electromagnetic simulation solids.

## 5. Routed-database timing results

| Metric (ns) | Slow library corner | Fast library corner |
|---|---:|---:|
| Worst setup slack | +1.2371 | +3.9562 |
| Worst hold slack | +0.3322 | +0.0220 |
| Setup TNS | 0 | 0 |
| Hold TNS | 0 | 0 |

| Setup | Hold |
|---|---|
| ![Setup slack](showcase/metrics/setup_slack.png) | ![Hold slack](showcase/metrics/hold_slack.png) |

The two analyses use the same routed SPEF. Fast hold margin is 22 ps. There are 53 unannotated drivers and an asynchronous reset input-delay warning. The later GDS-level fill is not included in this timing qualification. These are not final-layout MCMM or silicon performance measurements. Power and area optimization comparisons are not claimed without verified corresponding data.

## 6. Physical verification

| Metric | Result |
|---|---:|
| Baseline DRC markers | 1,123 |
| After process-density fill | 1,033 |
| After PolyRes restoration | 1,033 |
| Removed markers | 90 |
| New marker signatures | 0 |
| Remaining non-pad markers | 0 |
| Core and I/O supply shape connectivity | 4/4 PASS (routed database) |
| OpenROAD antenna net / pin violations | 0 / 0 |

![DRC regression](showcase/metrics/drc_regression.png)

Remaining markers: Pad.kR 576, Pad.fR_* 453, Pad.d1R 4. The markers predate the ECO and have not been waived. Manufacturing DRC remains FAIL. No reported non-pad markers in the tested comprehensive deck does not imply all manufacturing rules are satisfied.

## 7. Electrical verification

| Diagnostic metric | Result |
|---|---:|
| Layout / reference devices (reduced flat netlists) | 11,197 / 11,197 |
| Matched device records in F5 | 11,194 |
| Device warnings in F5 | 3 |
| Matched nets / total nets | 5,578 / 5,580 |
| Independent diagnostic terminal checks | 44,352 |
| Diagnostic model / terminal mismatches | 0 / 0 |
| External label attachments | 50 / 50 |
| Formal full-chip LVS | FAIL |

The topology audit used a model-preserving reassignment of two device correspondences and supported terminal interchange assumptions in the saved diagnostic comparison. It does not establish parameter equivalence or substitute for formal LVS. Independent library-only runs reproduced tap area/perimeter incompatibilities. See [LVS investigation](docs/LVS_INVESTIGATION.md).

## 8. Reproduction scope

The included `flow/config.mk` targets **the digital core**, not the historical full-chip run. With a compatible OpenROAD-flow-scripts checkout and IHP platform installed, start a core implementation from its `flow` directory:

```bash
make DESIGN_CONFIG=/absolute/path/to/audioguard_sg13g2_portfolio/flow/config.mk
```

The full-chip wrapper and chip SDC are included for inspection. Reproducing the archived full-chip results also requires the exact full-chip ORFS configuration, pad placement, library views, stage inputs, ECO/fill/verification scripts and pinned tool revisions. Those are not all distributed in this curated repository. No claim is made that the command above reproduces the showcased GDS or timing values.

Tools used in the historical investigation include OpenROAD (26Q4-1798-g6932b6296c), KLayout 0.30.12, OpenRCX, Python, Ruby and Tcl. The diagnostic LVS PDK revision was `e73adb4045731ddec21634146d536380057f6a26`; the comprehensive DRC regression used a separate Ciel-installed deck revision `c4b8b4e5e7a05f375cca3815d51b3a37721fbf5c`.

## 9. Repository contents

- `rtl/` — digital core and SG13G2 chip wrapper.
- `tb/` — directed self-checking core testbench.
- `flow/` — core ORFS starting configuration and core/chip SDCs.
- `scripts/` — core simulation helper and GDS-to-Blender visualization utilities.
- `showcase/` — 24 actual implementation, layout, 3D CAD and simulation images; portable GTKWave configuration; [metrics CSV](showcase/metrics/implementation_metrics.csv).
- `docs/` — architecture, [simulation](docs/SIMULATION_RESULTS.md), [physical implementation](docs/PHYSICAL_DESIGN.md), [3D visualization](docs/3D_VISUALIZATION.md), ECO methodology, LVS investigation and release limitations.

Large implementation archives, raw verification databases, third-party library collateral and workstation-specific logs are retained locally, not included here. See [release status](docs/RELEASE_STATUS.md) for remaining manufacturing requirements. The implementation is an engineering candidate, not an approved tapeout design.
