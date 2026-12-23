# Asset Licensing Manifest

All 3D models in `godot_project/assets/models/` are generated in-house using Blender 5.3.1 via `tools/generate_assets.py` for *String Theory: Thermal Frontiers* and carry **no external third-party restrictions** (Project-authored / original geometry). Preview verification renders are stored in `docs/renders/`.

## Coordinate & Pivot Standard
- Blender Z-up (`+Z` up, `-Y` front, `+X` right) → Godot glTF Y-up (`+Y` up, `+Z` front, `+X` right).
- Origin `(0, 0, 0)` at bottom-center floor contact (`z = 0.0` in Blender).

| Asset File | Description | Source / Author | License |
|---|---|---|---|
| `guitar_lp.glb` | Single-cut arched-top Les Paul style (24.75", 22 frets, 3+3 headstock, 2 humbuckers, stopbar) | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `guitar_strat.glb` | Double-cut Stratocaster style (25.5", pickguard, 3 single-coils, 6-in-line) | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `guitar_tele.glb` | Single-cut Telecaster style (25.5", black pickguard, bridge & control plates) | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `guitar_superstrat.glb` | Sculpted modern Superstrat (25.5", dual humbuckers, 6-in-line) | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `guitar_v.glb` | Angular Flying V (24.75", 3+3 headstock, 2 humbuckers) | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `guitar_acoustic.glb` | Spruce-top dreadnought acoustic guitar (645 mm scale) | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `guitar_stand.glb` | Upright A-frame folding stand with padded U-cradle & backrest | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `wall_mount.glb` | Wood & padded-fork wall guitar hanger | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `tube_amp.glb` | Combo guitar amplifier with grille, brass panel, 6 knobs, handle | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `pedalboard.glb` | Angled 5-stompbox guitar effects pedalboard | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `guitar_case.glb` | Hinged hardshell guitar case with plush interior & openable `CaseLidPivot` | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `study_desk.glb` | Student desk with monitor, keyboard, notebook, engineering notes | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `bed_frame.glb` | Student bed with headboard, mattress, blanket, 2 pillows | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `sofa.glb` | 2-seat fabric apartment sofa with cushions | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `bookshelf.glb` | 4-tier wooden bookcase stocked with books | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `palm_tree.glb` | Tapered ringed curved trunk with 14 arched multi-segment fronds | `tools/generate_characters_and_foliage.py` (Blender 5.3.1) | Original / Project-authored |
| `street_tree.glb` | Branched trunk with layered organic foliage canopy | `tools/generate_characters_and_foliage.py` (Blender 5.3.1) | Original / Project-authored |
| `planter_shrub.glb` | Beveled stone street planter with leafy shrub | `tools/generate_characters_and_foliage.py` (Blender 5.3.1) | Original / Project-authored |
| `streetlamp.glb` | Fluted lamppost with curved gooseneck arm & lantern | `tools/generate_characters_and_foliage.py` (Blender 5.3.1) | Original / Project-authored |
| `character_female_suit.glb` | Rigged female academic professor/student (51 bones, blazer, slacks, optional glasses, Idle/Walk/Talk) | Quaternius Universal Modular Women + UAL (`tools/vendor/quaternius_cc0/LICENSE_CC0.txt`), customized via `tools/build_characters.py` | CC0 1.0 Public Domain |
| `character_female_casual.glb` | Rigged female casual student/engineer (51 bones, Idle/Walk/Talk) | Quaternius Universal Modular Women + UAL (`tools/vendor/quaternius_cc0/LICENSE_CC0.txt`), customized via `tools/build_characters.py` | CC0 1.0 Public Domain |
| `character_male_casual.glb` | Rigged male luthier/student (49 bones, Idle/Walk/Talk) | Quaternius Universal Modular Men + UAL (`tools/vendor/quaternius_cc0/LICENSE_CC0.txt`), customized via `tools/build_characters.py` | CC0 1.0 Public Domain |
| `character_male_suit.glb` | Rigged male formal blazer character (49 bones, Idle/Walk/Talk) | Quaternius Universal Modular Men + UAL (`tools/vendor/quaternius_cc0/LICENSE_CC0.txt`), customized via `tools/build_characters.py` | CC0 1.0 Public Domain |
| `character_human.glb` | Compatibility alias matching `character_male_casual.glb` | Quaternius CC0 via `tools/build_characters.py` | CC0 1.0 Public Domain |
| `oscilloscope_cart.glb` | Rolling laboratory oscilloscope & analyzer cart | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `lab_stool.glb` | Adjustable 5-caster laboratory stool | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `parked_car.glb` | Stylized compact sedan for street parking | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `assets/equations/*.png` | High-DPI transparent STIX LaTeX equation textures (`eq_ideal_string`, `eq_cents`, `eq_thermal_strain`, `eq_first_law`, `eq_radiation`) | `tools/render_equations.py` (Matplotlib MathText) | Original / Project-authored |

Audio effects and ambient music in `godot_project/scripts/audio_manager.gd` are synthesized procedurally via `AudioStreamGenerator`.

## Poly Haven CC0 Visual Benchmark PBR Textures (1K) & HDRI

All Poly Haven assets are licensed under **CC0 1.0 Universal (Public Domain)** with no attribution required (documented here for traceability). Fetched via `tools/fetch_polyhaven_benchmark.py`.

| Local Asset Path | Poly Haven ID | Source URL | Authors | License | Modifications |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `godot_project/assets/textures/pbr/asphalt/*` | `asphalt_02` | `https://polyhaven.com/a/asphalt_02` | Rob Tuytel | CC0 1.0 Universal | 1K JPG (`albedo`, `normal` DX->GL, `roughness`, `ao`) |
| `godot_project/assets/textures/pbr/concrete/*` | `brushed_concrete` | `https://polyhaven.com/a/brushed_concrete` | Dario Barresi, Dimitrios Savva | CC0 1.0 Universal | 1K JPG PBR maps for sidewalks & curbs |
| `godot_project/assets/textures/pbr/brick/*` | `brick_wall_005` | `https://polyhaven.com/a/brick_wall_005` | Dario Barresi, Dimitrios Savva | CC0 1.0 Universal | 1K JPG PBR maps for storefront masonry |
| `godot_project/assets/textures/pbr/stucco/*` | `grey_plaster` | `https://polyhaven.com/a/grey_plaster` | Rob Tuytel | CC0 1.0 Universal | 1K JPG PBR maps for SoCal stucco & interior plaster |
| `godot_project/assets/textures/pbr/hardwood/*` | `laminate_floor_02` | `https://polyhaven.com/a/laminate_floor_02` | Dario Barresi, Charlotte Baglioni | CC0 1.0 Universal | 1K JPG PBR maps for apartment flooring |
| `godot_project/assets/textures/pbr/tile/*` | `checkered_pavement_tiles` | `https://polyhaven.com/a/checkered_pavement_tiles` | Amal Kumar | CC0 1.0 Universal | 1K JPG PBR maps |
| `godot_project/assets/textures/pbr/fabric/*` | `cotton_jersey` | `https://polyhaven.com/a/cotton_jersey` | colormass, Rico Cilliers | CC0 1.0 Universal | 1K JPG seamless weave PBR maps for dark acoustic showroom carpet |
| `godot_project/assets/textures/pbr/leather/*` | `brown_leather` | `https://polyhaven.com/a/brown_leather` | Rob Tuytel | CC0 1.0 Universal | 1K JPG PBR maps |
| `godot_project/assets/textures/pbr/guitar_wood/*` | `wood_floor` | `https://polyhaven.com/a/wood_floor` | Dimitrios Savva | CC0 1.0 Universal | 1K JPG PBR maps for showroom acoustic wood wall & risers |
| `godot_project/assets/textures/pbr/metal_steel/*` | `metal_plate` | `https://polyhaven.com/a/metal_plate` | Rob Tuytel | CC0 1.0 Universal | 1K JPG PBR maps for storefront trim & wall rails |
| `godot_project/assets/textures/pbr/grass/*` | `grass_ground` | `https://polyhaven.com/a/grass_ground` | Charlotte Baglioni | CC0 1.0 Universal | 1K JPG PBR maps for turf lawn |
| `godot_project/assets/hdri/socal_day_1k.hdr` | `citrus_orchard_puresky` | `https://polyhaven.com/a/citrus_orchard_puresky` | Dimitrios Savva, Jarod Guest | CC0 1.0 Universal | 1K outdoor equirectangular HDRI sky/IBL |

## Poly Haven CC0 Visual Benchmark 3D Models (1K)

Packed in Blender 5.3.1 via `tools/upgrade_benchmark_hero_assets.py` with centered XZ and grounded `z=0` floor pivots into `godot_project/assets/models/benchmark/`.

| Local GLB | Poly Haven ID | Source URL | Authors | License | Modifications |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ph_courtyard_tree.glb` | `island_tree_01` | `https://polyhaven.com/a/island_tree_01` | Rob Tuytel, Rico Cilliers | CC0 1.0 Universal | Centered/grounded pivot; canopy thinned & decimated (~17K tris) + JPEG textures |
| `ph_shade_tree.glb` | `jacaranda_tree` | `https://polyhaven.com/a/jacaranda_tree` | Rob Tuytel, Rico Cilliers | CC0 1.0 Universal | Centered/grounded pivot; leaf islands thinned & decimated (~18K tris) + JPEG textures |
| `ph_street_lamp.glb` | `street_lamp_01` | `https://polyhaven.com/a/street_lamp_01` | Josh Dean | CC0 1.0 Universal | Centered & grounded pivot in Blender |
| `ph_street_bench.glb` | `modular_street_seating` | `https://polyhaven.com/a/modular_street_seating` | Stuart Attenborrow | CC0 1.0 Universal | Centered & grounded pivot in Blender |
| `ph_fire_hydrant.glb` | `fire_hydrant` | `https://polyhaven.com/a/fire_hydrant` | Goncalo Felicio | CC0 1.0 Universal | Centered & grounded pivot in Blender |
| `ph_planter_box.glb` | `planter_box_01` | `https://polyhaven.com/a/planter_box_01` | James Ray Cock | CC0 1.0 Universal | Centered & grounded pivot in Blender |
| `ph_shrub.glb` | `shrub_01` | `https://polyhaven.com/a/shrub_01` | Rico Cilliers | CC0 1.0 Universal | Centered & grounded pivot in Blender |
| `ph_sofa.glb` | `sofa_03` | `https://polyhaven.com/a/sofa_03` | Fran Calvente | CC0 1.0 Universal | Centered & grounded pivot in Blender |
| `ph_coffee_table.glb` | `modern_coffee_table_01` | `https://polyhaven.com/a/modern_coffee_table_01` | Amin | CC0 1.0 Universal | Centered & grounded pivot in Blender |
| `ph_desk.glb` | `metal_office_desk` | `https://polyhaven.com/a/metal_office_desk` | Ulan Cabanilla | CC0 1.0 Universal | Centered & grounded pivot in Blender |
| `ph_desk_lamp.glb` | `desk_lamp_arm_01` | `https://polyhaven.com/a/desk_lamp_arm_01` | Yann Kervran, Kuutti Siitonen | CC0 1.0 Universal | Centered & grounded pivot in Blender |
| `ph_lounge_chair.glb` | `mid_century_lounge_chair` | `https://polyhaven.com/a/mid_century_lounge_chair` | Kuutti Siitonen | CC0 1.0 Universal | Centered & grounded pivot in Blender |
| `ph_potted_plant.glb` | `potted_plant_02` | `https://polyhaven.com/a/potted_plant_02` | Rico Cilliers | CC0 1.0 Universal | Centered & grounded pivot in Blender |
| `ph_bookshelf.glb` | `wooden_bookshelf_worn` | `https://polyhaven.com/a/wooden_bookshelf_worn` | Ulan Cabanilla | CC0 1.0 Universal | Centered & grounded pivot in Blender |

## Benchmark Hero Assets (Project-Authored / Upgraded)

| Asset | Source / Base | License | Modifications |
| :--- | :--- | :--- | :--- |
| `godot_project/assets/models/benchmark/ph_palm_tree.glb` | Project-original Blender script (`tools/upgrade_benchmark_hero_assets.py`) | Original project asset (MIT/CC0 compatible) | Curved ringed California Fan Palm trunk (~3.5K tris) with 22 multi-segment pleated palm fronds |
| `godot_project/assets/models/benchmark/character_benchmark_pro.glb` | Quaternius Universal Animation Library (`UAL1_Standard.glb`, `UAL2_Standard.glb`) | CC0 1.0 Universal | Per-material seam smoothing on body/clothing while preserving crisp facial/eye/hair topology and 49-bone `Idle_Loop`, `Walk_Loop`, `Idle_Talking_Loop` anims |
| `godot_project/assets/models/benchmark/guitar_hero_strat_benchmark.glb` | Project-original Blender script (`tools/upgrade_benchmark_hero_assets.py`) | Original project asset (MIT/CC0 compatible) | Contoured S-style body with forearm bevel, flush 3-ply pickguard with screws, 3 single-coil pickups with 18 pole pieces, 22 frets + pearl inlays, stepped scroll headstock + walnut plug, 6-saddle bridge, boat jack, and flush-mounted `PegPivot_0..5` tuners |
