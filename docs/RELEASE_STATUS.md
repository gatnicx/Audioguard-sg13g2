# AUDIOGUARD — Engineering Release

## Design information

- Process: IHP SG13G2, 130 nm
- Top-level design: audioguard_chip
- Target operating frequency: 100 MHz
- Implementation: Full-chip digital ASIC with I/O pad ring
- Release classification: Engineering portfolio candidate

## Completed implementation

- RTL design and verification
- Logic synthesis
- Floorplanning and power planning
- Placement and clock tree synthesis
- Global and detailed routing
- Post-route hold ECO
- Physical filler restoration
- Process density filling
- PolyRes recognition-layer restoration
- Cross-corner routed-database timing analysis
- Power-network connectivity checks
- Antenna verification
- Electrical topology qualification
- Full PDK DRC regression

## Timing results

| Metric | Slow corner | Fast corner |
|---|---:|---:|
| Worst setup slack | +1.2371 ns | +3.9562 ns |
| Worst hold slack | +0.3322 ns | +0.0220 ns |
| Setup TNS | 0 | 0 |
| Hold TNS | 0 | 0 |

Timing results apply to the preserved routed OpenROAD
database and associated SPEF.

The later GDS-level density filling has not been qualified
using independent fill-aware parasitic extraction.

## Electrical qualification

- Layout devices: 11,197
- Reference devices: 11,197
- Bijective net correspondence: 5,580
- Device terminals audited: 44,352
- Diagnostic terminal mismatches: 0
- External port attachments verified: 50 of 50

The model-preserving diagnostic topology audit passed.

Formal full-chip LVS remains FAIL, with three device
warnings and two net mismatches in the F5 comparison.

Independent upstream I/O library regression reproduced
tap area/perimeter incompatibilities.

The experimental reference is not a qualified golden
manufacturing reference.

## Physical verification

- Original DRC markers: 1,123
- Latest candidate DRC markers: 1,033
- Removed density-related markers: 90
- New markers introduced: 0
- Remaining non-pad markers: 0

All remaining reported markers belong to pad-rule
categories.

No packaging-rule waiver has been approved.

Formal manufacturing DRC remains FAIL.

## Remaining manufacturing requirements

1. Qualified tap parameter and library reference compatibility.
2. Formal full-chip LVS closure.
3. Packaging-specific pad-rule correction or approved disposition.
4. Fill-aware parasitic extraction and final-layout STA.
5. Complete parasitic annotation and timing constraint qualification.
6. Reset recovery/removal and synchronizer qualification.
7. IR-drop and electromigration verification.
8. Final manufacturing release authorization.

## Release decision

ENGINEERING_IMPLEMENTATION=COMPLETED_WITH_LIMITATIONS
PORTFOLIO_RELEASE=ELIGIBLE_FOR_PUBLICATION_REVIEW
FORMAL_FULLCHIP_LVS=FAIL
FORMAL_MANUFACTURING_DRC=FAIL
MANUFACTURING_SIGNOFF=INCOMPLETE
TAPEOUT_RELEASE=NOT_APPROVED
