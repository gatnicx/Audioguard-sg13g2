# Full-chip LVS investigation

## Evidence and methodology

An earlier core-level LVS passed; full-chip LVS did not. The full-chip investigation identified missing PolyRes markers in the original I/O layout, tap declaration reader incompatibility and hierarchical substrate/parallel-device representations. Independent upstream library geometry supplied the missing recognition markers. Diagnostic CDL copies normalized tap syntax and propagated explicitly inspected substrate interfaces. These copies are not qualified golden manufacturing references. Source files and the pinned deck were preserved and no parameter tolerance relaxation was used.

In the flat F5 comparison, 11,197 devices and 5,580 nets exist on each side. The actual cross-reference reports 11,194 matched devices, three warnings and two mismatched nets (VSS and IOVSS). Two warning pairs exchange a VSS-connected diode and tap; the third is an IOVSS tap comparison. A diagnostic reassignment restores same-model correspondence without modifying the LVS database.

| Independent topology audit (reduced diagnostic netlists) | Count |
|---|---:|
| Exact device-terminal signatures | 7,390 |
| MOS source/drain interchange only | 3,792 |
| RPPD end interchange only | 15 |
| Device terminals inspected | 44,352 |
| Model or terminal mismatches | 0 |
| Bijective net correspondence | 5,580 |
| Physical external label attachments | 50/50 |

The audit uses the saved F5 net mapping, the diagnostic pair reassignment and non-strict terminal symmetry assumptions; it does not prove all device parameters or independent reference validity. Synthetic comparator positive and negative controls behaved as expected, but the cross-class pairing was not reproduced in isolation.

## Remaining tap incompatibility

| Flat tap group | Extracted area (µm²) | Reference area (µm²) | Extracted perimeter (µm) | Reference perimeter (µm) |
|---|---:|---:|---:|---:|
| VSS | 1,674.8136 | 1,653.0835 | 11,240.016 | 2,027.04 |
| IOVSS | 398,470.66315 | 397,882.31475 | 83,524.818 | 31,858.26 |

The original reference tap declarations with explicit units approximately satisfy P = 4√A. The pinned extraction/combination methodology uses geometric junction boundaries and sums per-device parameters. This mathematical observation is not a foundry-approved alternate perimeter convention. The unused I/O inverter with a missing perimeter unit is unreachable from the audited chip reference hierarchy.

Independent library-only tests with pristine upstream GDS and tap-syntax-normalized CDL (unchanged dimensional values) yielded:

| Cell | Result | Observation |
|---|---|---|
| RCClampResistor | PASS | Reduced RPPD width 1 µm, length 520 µm |
| LevelUpInv | FAIL | Tap area 1.053 vs 1.051 µm²; perimeter 7.62 vs 4.10 µm |
| Filler4000 | FAIL | Four extracted taps vs two reference taps; perimeter and area discrepancies |

This independently reproduces library-view/extraction incompatibilities, but does not establish that every full-chip mismatch is benign. Do not substitute extracted dimensions into the reference or disable tap extraction to claim signoff.

## Disposition

**Formal full-chip LVS: FAIL.** Diagnostic connectivity consistency and external port attachment are qualified evidence, not manufacturing signoff. A qualified reference/runset correction, explanation of remaining pairing behavior, strict LVS rerun and negative controls remain necessary. The full verification database and logs are preserved in the local archive.
