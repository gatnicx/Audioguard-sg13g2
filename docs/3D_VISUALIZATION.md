# Full-chip 3D CAD study

[Project overview](../README.md) · [Physical design](PHYSICAL_DESIGN.md)

## 1. Source and scope

The source is the density-filled, PolyRes-restored AUDIOGUARD GDS candidate (`audioguard_chip`, DBU 0.001 µm, bounding box 0–2,000 µm on both axes). The geometry is a visualization of selected drawing layers, not a complete process model or tapeout-approved layout. Original source checksums were preserved. The original GDS and full CAD archive remain local; only the images and reusable mesh scripts are published here.

## 2. Full-die views

| Upper-metal overview | Seven-metal-layer overview |
|---|---|
| ![TopMetal1, TopVia2, TopMetal2](../showcase/3d_cad/01_fullchip_upper_metals.png) | ![All seven metals without vias](../showcase/3d_cad/02_fullchip_metal_stack.png) |
| **Active and gate-poly overview** | **Combined nine-component overview** |
| ![Active and gate poly](../showcase/3d_cad/03_fullchip_feol.png) | ![Active, gate poly and seven metals](../showcase/3d_cad/06_fullchip_combined.png) |

The four full-die Blender renders use 10× vertical exaggeration for visibility. Horizontal dimensions are unchanged. The underlying study scenes retain the nominal scale (1 Blender unit = 100 µm). Open regions reflect the selected layer geometry; this is not a view of a solid silicon substrate.

## 3. Regional studies

| Core tile (7,8) | Peripheral tile (10,15) |
|---|---|
| ![Core geometry](../showcase/3d_cad/04_core_detail.png) | ![I/O region geometry](../showcase/3d_cad/05_io_pad_detail.png) |

Each 125 × 125 µm tile contains the available selected components at nominal vertical scale. The core tile spans X 875–1,000 µm, Y 1,000–1,125 µm and has 1,006,980 triangles. The peripheral tile spans X 1,250–1,375 µm, Y 1,875–2,000 µm and has 176,520 triangles. Layer colors identify visualization materials, not electrical nets. Specific signal or power-net identities require correlation with the layout database.

## 4. gds3xtrude and OpenSCAD

| Full-die top metals | Detailed core crop |
|---|---|
| ![OpenSCAD full-chip selected metals](../showcase/3d_cad/07_openscad_fullchip.png) | ![OpenSCAD local multilayer view](../showcase/3d_cad/08_openscad_core_detail.png) |

The full-die OpenSCAD model uses TopMetal1 and TopMetal2 only. The regional crop uses the supplied SG13G2 visualization stack. The views are complementary to the KLayout-to-Blender scenes. The full-die image is a near-top view; the local view makes vertical connections more apparent. OpenSCAD 2021.01, gds3xtrude 0.0.13 and SolidPython 1.1.3 were used. Setuptools 80.9.0 retained the legacy `pkg_resources` dependency in the separate extrusion environment. The editable SCAD files are retained locally.

## 5. Nominal visualization layer stack

| Extrusion component | GDS layer/datatype | Bottom–top (nm) |
|---|---|---:|
| Activ | 1/0 | 0–400 |
| GatPoly | 5/0 | 402.5–562.5 |
| ContactActive (contact minus poly) | 6/0 | 400–1,040 |
| ContactPoly (contact intersect poly) | 6/0 | 562.5–1,040 |
| Metal1 | 8/0 | 1,040–1,460 |
| Via1 | 19/0 | 1,460–2,000 |
| Metal2 | 10/0 | 2,000–2,490 |
| Via2 | 29/0 | 2,490–3,030 |
| Metal3 | 30/0 | 3,030–3,520 |
| Via3 | 49/0 | 3,520–4,060 |
| Metal4 | 50/0 | 4,060–4,550 |
| Via4 | 66/0 | 4,550–5,090 |
| Metal5 | 67/0 | 5,090–5,580 |
| TopVia1 | 125/0 | 5,580–6,430 |
| TopMetal1 | 126/0 | 6,430–8,430 |
| TopVia2 | 133/0 | 8,430–11,230 |
| TopMetal2 | 134/0 | 11,230–14,230 |

The 17 extrusion components are derived from 16 drawing-layer pairs (contacts are split in two). The height is nominally 14.23 µm. FEOL dimensions and contact treatment are simplified visualization assumptions, not a foundry-certified cross section.

## 6. Full-chip mesh architecture and results

```mermaid
flowchart LR
    GDS[Final GDS candidate] --> TILE[125 um spatial tiles]
    TILE --> MASK[Recursive selected-layer regions]
    MASK --> CLIP[Clip and merge planar polygons]
    CLIP --> PRISM[Convex decomposition and prism extrusion]
    PRISM --> NPZ[Layer-tile mesh arrays and manifest]
    NPZ --> BLEND[Selectable Blender collections]
    BLEND --> PNG[Presentation renders]
```

| Metric | Detailed tiled archive |
|---|---:|
| Spatial tiles processed / nonempty | 256 / 251 |
| Selected extrusion components | 17 |
| Nonempty mesh batches | 2,882 |
| Vertices | 56,257,560 |
| Triangles | 84,386,284 |
| NPZ storage | 1.5732 GiB |
| ContactActive triangles | 64,705,860 (76.7%) |
| Seven-metal-only triangles | 1,601,880 |
| Combined nine-component triangles | 3,145,612 |

The upper-metal qualification used 250 µm tiles, 164 mesh batches and 1,181,180 triangles. The detailed export used 125 µm tiles. The summed absolute reported footprint-area differences were approximately 0.000010 µm² at the displayed precision. This is an area-accounting diagnostic, not a proof of geometrical or electrical equivalence. The detailed archive is checksummed and can be queried by tile or layer without repeating the GDS extraction.

## 7. Reuse with a locally available GDS

The included [mesh exporter](../scripts/visualization/export_chip_meshes.py) and [scene builder](../scripts/visualization/build_blender_scene.py) operate on a separately supplied GDS or the resulting mesh directory. The input GDS is not distributed here. Use Python with NumPy and the KLayout database bindings; the scene builder runs inside Blender (tested locally with Blender 5.0.1).

From the repository root, set `FINAL_GDS` to the absolute path of your own authorized input GDS and use an empty output workspace outside the repository:

```bash
: "${FINAL_GDS:?Set FINAL_GDS to an authorized local GDS file}"
MODEL_ROOT="$HOME/audioguard_3d_study_example"
mkdir -p "$MODEL_ROOT"
MESH_DIR="$(mktemp -d "$MODEL_ROOT/meshes.XXXXXX")"
python scripts/visualization/export_chip_meshes.py \
    --gds "$FINAL_GDS" --top audioguard_chip \
    --tile-um 125 --layers all --out "$MESH_DIR"
blender -b -t 4 --python-exit-code 1 \
    -P scripts/visualization/build_blender_scene.py -- \
    --mesh-dir "$MESH_DIR" \
    --layers Activ,GatPoly,Metal1,Metal2,Metal3,Metal4,Metal5,TopMetal1,TopMetal2 \
    --out "$MODEL_ROOT/combined.blend"
blender -b -t 4 --python-exit-code 1 \
    -P scripts/visualization/build_blender_scene.py -- \
    --mesh-dir "$MESH_DIR" --tile 7,8 --layers all \
    --out "$MODEL_ROOT/core.blend"
```

Use a new output filename if a `.blend` file already exists. The exporter requires an empty output directory. The scene builder preserves layer collections and tile identifiers. The local 9.7 GiB WSL environment was used for separate practical scenes; simultaneous assembly of all 84.4 million triangles was not attempted. Keep generated manifests and `.blend` files local: they can embed input paths. No external PDK library views are included.

## 8. Limitations

Separate density-fill datatypes, passivation, implants, dielectric volumes, doping profiles and other recognition masks are not fully represented. Contacts and vias are present in the detailed archive but omitted from some overview scenes. The tiled prisms have internal boundaries and are not validated mechanical, thermal, EM or manufacturing solids. The original GDS remains the reference for layout measurements, and the formal signoff status remains as documented in [RELEASE_STATUS.md](RELEASE_STATUS.md).
