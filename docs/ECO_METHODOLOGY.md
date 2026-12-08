# Post-route ECO and physical qualification

## Methodology

The historical flow was preserved and changes were made in separate experimental checkpoints. The hold repair was followed by legalization, power/ground reconnection, affected-net classification, routing-guide and connectivity inspection, incremental routing experiments, physical filler restoration and parasitic extraction. The selected routed implementation has positive setup and hold margins at the tested slow and fast library corners. The archive preserves intermediate and final verification evidence; this public subset is not a complete ECO replay kit.

| Routed-database quantity | Result |
|---|---:|
| Physical instances | 10,795 |
| Nets | 1,269 |
| Regular signal / clock wires | 1,167 / 52 |
| Guided unrouted signal nets | 0 |
| RC-extracted nets | 1,265 |
| Extracted resistor segments | 7,039 |
| Extracted coupling capacitors | 9,501 |
| Core and I/O power shape connectivity | 4/4 PASS |

## Timing and constraint scope

At 10 ns clock period, the slow setup/hold worst slacks are +1.2371/+0.3322 ns and the fast setup/hold slacks are +3.9562/+0.0220 ns. Both setup and hold TNS are zero at each tested corner. These reports use the same earlier routed SPEF; 53 drivers are unannotated (30 external inputs, 16 output pad terminals, 7 clock load-cell outputs). The reset port has an input-delay warning and an existing false-path constraint. Reset recovery/removal, constraint completeness and annotation coverage need further qualification. The positive 22 ps fast hold margin is not evidence of robustness to later process fill.

## GDS-level changes and DRC regression

The original baseline contained 1,123 comprehensive DRC markers. Staged process-density fill removed 90, introducing no new marker signatures in the tested report comparison. The subsequent PolyRes recognition-layer restoration inserted 27 polygons into two I/O library cell definitions on layer 128/0, based on independent upstream geometry; audited unrelated geometry/hierarchy remained unchanged. The restored candidate retained all 1,033 previous pad marker signatures and introduced no new ones. This is a regression result, not manufacturing DRC closure.

| Remaining rule | Markers |
|---|---:|
| Pad.kR | 576 |
| Pad.fR_M2 | 194 |
| Pad.fR_M3 | 50 |
| Pad.fR_M4 | 50 |
| Pad.fR_M5 | 50 |
| Pad.fR_TM1 | 50 |
| Pad.fR_TM2 | 59 |
| Pad.d1R | 4 |

The pad-rule disposition requires packaging-specific review; no waiver is approved. IR drop and electromigration are not established by shape connectivity checks. The later GDS-level fill requires independent fill-aware parasitic extraction and timing analysis before manufacturing release.

See the [release status](RELEASE_STATUS.md) and [metrics](../showcase/metrics/implementation_metrics.csv).
