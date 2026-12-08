# Physical implementation and qualification

[Project overview](../README.md) · [ECO methodology](ECO_METHODOLOGY.md) · [Release status](RELEASE_STATUS.md)

## 1. Design scope and constraints

The implemented full-chip wrapper `audioguard_chip` contains the digital `audioguard_top` core, reset synchronization and I/O pads. The die bounding box is 2 × 2 mm. The physical database contains 10,795 instances (including physical-only instances) and 1,269 nets. There are 30 signal inputs, 16 signal outputs and four physical supply connections. The 100 MHz clock target has a 10 ns period, 0.2 ns uncertainty and 2 ns nominal I/O delays in the reviewed constraints. The asynchronous reset is excluded by an existing false-path constraint; this does not establish recovery/removal qualification.

## 2. RTL-to-layout flow

| Stage | Engineering focus | Evidence |
|---|---|---|
| Synthesis | Map the digital logic to SG13G2 standard cells | Historical synthesis flow |
| Floorplan | Die/core geometry and pad integration | [Floorplan](../showcase/physical_design/01_floorplan.png) |
| Power planning | Core VDD/VSS and I/O IOVDD/IOVSS networks | [Power plan](../showcase/physical_design/02_power_plan.png) |
| Placement | Global and detailed placement of cells | [Placement](../showcase/physical_design/03_placement.png) |
| CTS | Clock distribution and buffer insertion | [CTS-stage layout](../showcase/physical_design/04_cts.png) |
| Routing | Global guides and detailed interconnect | [Routing](../showcase/physical_design/05_routing.png) |
| Post-route ECO | Hold repair, legalization, PG reconnection and routing recovery | [Final ECO database](../showcase/physical_design/06_final_eco.png) |
| Layout postprocessing | GDS-level density fill and PolyRes marker restoration | [Final GDS candidate](../showcase/layout/01_fullchip_gds.png) |

The images represent actual implementation-stage databases or the final GDS candidate as labelled. The CTS image is not a dedicated clock-tree graph. The included ORFS configuration is for core reproduction; the complete historical full-chip flow is not packaged.

## 3. Routed database results

| Metric | Value |
|---|---:|
| Regular routed nets | 1,219 |
| Regular routed signal nets | 1,167 |
| Regular routed clock nets | 52 |
| Guided unrouted signal nets | 0 |
| Supply shape-connectivity checks | 4/4 PASS |
| OpenROAD antenna net/pin violations | 0/0 |

Special wires and pad-only connections are handled separately from regular signal routing. Supply shape connectivity is not an IR-drop or electromigration qualification.

## 4. Static timing analysis

| Library corner | Worst setup slack (ns) | Worst hold slack (ns) | Setup/hold TNS (ns) |
|---|---:|---:|---:|
| Slow | +1.2371 | +0.3322 | 0 / 0 |
| Fast | +3.9562 | +0.0220 | 0 / 0 |

| Setup | Hold |
|---|---|
| ![Setup slack](../showcase/metrics/setup_slack.png) | ![Hold slack](../showcase/metrics/hold_slack.png) |

The slow and fast library analyses share the same routed SPEF; they are not independent RC corners. The remaining fast hold margin is 22 ps. There are 53 unannotated drivers and an asynchronous reset input-delay warning. The subsequent GDS-only process fill has not been included in qualified extraction or timing analysis. No final-layout MCMM or fabricated-chip performance claim is made.

## 5. Physical and electrical verification

![DRC regression](../showcase/metrics/drc_regression.png)

The comprehensive DRC regression decreases from 1,123 to 1,033 markers after density filling. PolyRes marker restoration introduces no new marker signatures. All remaining markers in the tested deck are pad-rule markers: 576 Pad.kR, 453 Pad.fR_* and four Pad.d1R. No waiver has been approved; formal manufacturing DRC remains FAIL.

The flat LVS diagnostic records 11,197 devices on each side, 11,194 matched device records, three device warnings and 5,578 matched nets out of 5,580. A separate model-preserving terminal audit gives zero diagnostic mismatches across 44,352 device terminals and 50/50 external label attachments. This is not strict parameter or golden-reference LVS closure. Formal full-chip LVS remains FAIL. The earlier digital core LVS passed, but that result does not qualify the full-chip wrapper and pad ring. See [LVS investigation](LVS_INVESTIGATION.md).

## 6. Engineering conclusion

The project demonstrates an RTL-to-GDSII engineering workflow, routed timing qualification, ECO routing recovery and disciplined signoff investigation. It is **not approved for tapeout**. The complete local archive preserves the routed database, GDS candidate, extraction inputs and detailed reports. See [metrics CSV](../showcase/metrics/implementation_metrics.csv) and [release status](RELEASE_STATUS.md) for the boundary of the claims.
