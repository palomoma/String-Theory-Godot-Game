# Asset Licensing Manifest

All 3D models in `godot_project/assets/models/` are prepared using Blender 5.3.1 for *String Theory: Thermal Frontiers* by combining CC0 external models, CC0 Poly Haven PBR materials, and project-authored precision instrument hardware (`tools/build_guitars_pro.py`, `tools/build_characters.py`, `tools/export_cc0_foliage.py`, `tools/generate_assets.py`). Preview verification renders are stored in `docs/renders/`.

## Coordinate & Pivot Standard
- Blender Z-up (`+Z` up, `-Y` front, `+X` right) → Godot glTF Y-up (`+Y` up, `+Z` front, `+X` right).
- Origin `(0, 0, 0)` at bottom-center floor contact (`z = 0.0` in Blender).

| Asset File | Description | Source / Author | License |
|---|---|---|---|
| `guitar_lp.glb` | Single-cut carved-top Les Paul style (24.75", 22 frets, 3+3 open-book headstock, keystone `PegPivot_0..5`, 4 seated top-hat knobs, 2 humbuckers, stopbar + Tune-O-Matic) | `tools/build_guitars_pro.py` (Blender 5.3.1) | Original / Project-authored |
| `guitar_strat.glb` | Sculpted CC0 S-style contoured body (`hh_guitar_stand_cc0.blend`, decimated & calibrated) paired with curved Fender scoop headstock, butterfly string trees, 3-ply beveled pickguard, `PegPivot_0..5`, `FinePivot_0..5`, `Pickups_*`, `Bridge_*`, `String_*` | `tools/build_guitars_pro.py` + `hh_guitar_stand_cc0.blend` (Rexodus) | CC0 1.0 + Project-authored rig |
| `guitar_tele.glb` | Single-cut Telecaster style (25.5", flat lower pickguard, Fender scoop headstock, ashtray bridge + chrome control plate, `PegPivot_0..5`) | `tools/build_guitars_pro.py` (Blender 5.3.1) | Original / Project-authored |
| `guitar_superstrat.glb` | CDT-contoured modern RG Superstrat (25.5", beveled horns, Floyd/hardtail swappable bridge, `FinePivot_0..5`, 6-in-line locking headstock) | `tools/build_guitars_pro.py` (Blender 5.3.1) | Original / Project-authored |
| `guitar_tod10.glb` | Tim Henson AZ-style modern carved body with flush Tree-of-Death fretboard inlay & swappable hardware | `tools/build_guitars_pro.py` (Blender 5.3.1) | Original / Project-authored |
| `guitar_v.glb` | Angular Flying V (24.75", trimmed inner pickguard, 3+3 chevron headstock, 2 humbuckers) | `tools/build_guitars_pro.py` (Blender 5.3.1) | Original / Project-authored |
| `guitar_acoustic.glb` | Spruce-top dreadnought acoustic guitar (645 mm scale, raised `RosetteRing`, brass bridge pins, 3+3 headstock) | `tools/build_guitars_pro.py` (Blender 5.3.1) | Original / Project-authored |
| `guitar_stand.glb` | Upright A-frame folding stand with padded U-cradle & backrest | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `wall_mount.glb` | Wood & padded-fork wall guitar hanger | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `tube_amp.glb` | Combo guitar amplifier with grille, brass panel, 6 knobs, handle | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `pedalboard.glb` | Angled 5-stompbox guitar effects pedalboard | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `guitar_case.glb` | Hinged hardshell guitar case with plush interior & openable `CaseLidPivot` | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `study_desk.glb` | Student desk with monitor, keyboard, notebook, engineering notes | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `bed_frame.glb` | Student bed with headboard, mattress, blanket, 2 pillows | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `sofa.glb` | 2-seat fabric apartment sofa with cushions | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `bookshelf.glb` | 4-tier wooden bookcase stocked with books | `tools/generate_assets.py` (Blender 5.3.1) | Original / Project-authored |
| `palm_tree.glb` | CC0 California Palm Tree (~15.8K tris, bark & frond alpha-tested PBR textures) | `tools/export_cc0_foliage.py` <- `palm_tree_cc0.blend` (Amanpreet Bajwa, BlenderKit) | CC0 1.0 Public Domain |
| `street_tree.glb` | Botanical Jacaranda branching shade tree + leaf cards | `tools/export_cc0_foliage.py` <- Poly Haven `jacaranda_tree` | CC0 1.0 Public Domain |
| `planter_shrub.glb` | Stone street planter box with branching green shrub | `tools/export_cc0_foliage.py` <- Poly Haven `planter_box_01` + `shrub_01` | CC0 1.0 Public Domain |
| `fp_guitar_arms.glb` | First-person rigged playing/carrying arms & hands aligned to guitar neck and body anchors | `tools/build_characters.py` (Quaternius CC0 rig base) | CC0 1.0 Public Domain |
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
| `godot_project/assets/textures/pbr/tonewood_maple/*` | `white_maple_veneer` | `https://polyhaven.com/a/white_maple_veneer` | Poly Haven CC0 contributors | CC0 1.0 Universal | 1K JPG PBR maps for maple necks & fretboards |
| `godot_project/assets/textures/pbr/tonewood_rosewood/*` | `rosewood_veneer1` | `https://polyhaven.com/a/rosewood_veneer1` | Poly Haven CC0 contributors | CC0 1.0 Universal | 1K JPG PBR maps for dark rosewood fretboards |
| `godot_project/assets/textures/pbr/tonewood_mahogany/*` | `sapele_veneer` | `https://polyhaven.com/a/sapele_veneer` | Poly Haven CC0 contributors | CC0 1.0 Universal | 1K JPG PBR maps for LP/acoustic bodies & necks |
| `godot_project/assets/textures/pbr/tonewood_flame/*` | `flamed_black_veneer` | `https://polyhaven.com/a/flamed_black_veneer` | Poly Haven CC0 contributors | CC0 1.0 Universal | 1K JPG PBR maps for flame maple guitar tops |
| `godot_project/assets/textures/pbr/tonewood_spruce/*` | `fine_grained_wood` | `https://polyhaven.com/a/fine_grained_wood` | Poly Haven CC0 contributors | CC0 1.0 Universal | 1K JPG PBR maps for acoustic soundboards |
| `godot_project/assets/textures/pbr/tonewood_walnut/*` | `american_walnut_veneer` | `https://polyhaven.com/a/american_walnut_veneer` | Poly Haven CC0 contributors | CC0 1.0 Universal | 1K JPG PBR maps for walnut veneer & showroom cabinetry |
| `godot_project/assets/textures/pbr/bark/*` | `palm_tree_bark` | `https://polyhaven.com/a/palm_tree_bark` | Poly Haven CC0 contributors | CC0 1.0 Universal | 1K JPG PBR maps for palm trunks |
| `godot_project/assets/textures/pbr/bark_shade/*` | `tree_bark_03` | `https://polyhaven.com/a/tree_bark_03` | Poly Haven CC0 contributors | CC0 1.0 Universal | 1K JPG PBR maps for broadleaf tree bark |
| `godot_project/assets/textures/pbr/painted_wall/*` | `white_stucco_02` | `https://polyhaven.com/a/white_stucco_02` | Poly Haven CC0 contributors | CC0 1.0 Universal | 1K JPG PBR maps for painted interior walls |
| `godot_project/assets/textures/pbr/soil/*` | `farm_soil` | `https://polyhaven.com/a/farm_soil` | Poly Haven CC0 contributors | CC0 1.0 Universal | 1K JPG PBR maps for planter beds |
| `godot_project/assets/textures/pbr/leaves/*` | `forest_leaves_02` | `https://polyhaven.com/a/forest_leaves_02` | Poly Haven CC0 contributors | CC0 1.0 Universal | 1K JPG PBR maps for ground/foliage detail |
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
| `godot_project/assets/models/benchmark/ph_palm_tree.glb` | `palm_tree_cc0.blend` (`tools/export_cc0_foliage.py`) | CC0 1.0 Universal | CC0 Palm Tree Medium Dense by Amanpreet Bajwa exported at 8.4m scale with downscaled 512px WEBP bark/frond maps |
| `godot_project/assets/models/benchmark/character_benchmark_pro.glb` | Quaternius Universal Animation Library (`UAL1_Standard.glb`, `UAL2_Standard.glb`) | CC0 1.0 Universal | Per-material seam smoothing on body/clothing while preserving crisp facial/eye/hair topology and 49-bone `Idle_Loop`, `Walk_Loop`, `Idle_Talking_Loop` anims |
| `godot_project/assets/models/benchmark/guitar_hero_strat_benchmark.glb` | Project-original Blender script (`tools/upgrade_benchmark_hero_assets.py`) | Original project asset (MIT/CC0 compatible) | Contoured S-style body with forearm bevel, flush 3-ply pickguard with screws, 3 single-coil pickups with 18 pole pieces, 22 frets + pearl inlays, stepped scroll headstock + walnut plug, 6-saddle bridge, boat jack, and flush-mounted `PegPivot_0..5` tuners |

## BlenderKit CC0 Library Sources (`tools/fetch_blenderkit_cc0.py`)

Raw `.blend` sources live in `tools/vendor/blenderkit_cc0/` (gitignored; metadata tracked in `tools/vendor/blenderkit_cc0/manifest.json`) and are processed into Godot-ready GLBs via `tools/export_cc0_foliage.py` and `tools/build_guitars_pro.py`.

| Slug | Title | Author | License | Source URL | Usage |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `palm_tree_cc0` | Palm Tree Medium Dense | Amanpreet Bajwa | CC0 1.0 Universal | `https://www.blenderkit.com/asset-gallery-detail/f9c65ca8-8ad7-4b2b-80c1-b3634862da1d/` | Exported to `palm_tree.glb` & `benchmark/ph_palm_tree.glb` |
| `urban_tree_cc0` | Decorative Urban Tree | Davide Tirindelli | CC0 1.0 Universal | `https://www.blenderkit.com/asset-gallery-detail/c8af7417-b4d3-4cff-8a7a-b0afdb5a577f/` | Fetched & archived in vendor cache (superseded at runtime by Poly Haven `jacaranda_tree`) |
| `hh_guitar_stand_cc0` | HH Guitar with stand | Rexodus | CC0 1.0 Universal | `https://www.blenderkit.com/asset-gallery-detail/e641b80c-75ec-4888-b900-d63ef76057fe/` | Sculpted CC0 S-style body mesh imported & rigged in `guitar_strat.glb` |
| `classic_guitar_cc0` | Classic Guitar | Rohma Ansari | CC0 1.0 Universal | `https://www.blenderkit.com/asset-gallery-detail/8e698ef0-7ab1-4fab-acd6-e5accda027c1/` | Reference & proportion study |
| `mayones_superstrat_cc0` | E-Guitar Mayones Duvell QATSI 2.0 | Joachim Bornemann | CC0 1.0 Universal | `https://www.blenderkit.com/asset-gallery-detail/97a1b115-70ff-433b-82c8-cb96ca915d1d/` | Reference & proportion study |
| `guitar_kitbash_cc0` | Guitar parts kitbash nr.1 | Joachim Bornemann | CC0 1.0 Universal | `https://www.blenderkit.com/asset-gallery-detail/992ebb75-e970-4893-b076-e4525c274d21/` | Hardware kitbash reference |

## Optional Manual Download: Sketchfab CC-BY Hero Guitars (Not Redistributed)

Sketchfab's authenticated `/download` API requires a user session (`HTTP 401`), so no Sketchfab assets are committed to this repository. If you choose to download these optional CC-BY guitars manually (with proper attribution if redistributed), save `.glb` files into `tools/vendor/sketchfab_ccby/`:

| Family | Title & Author | License | Format | Exact Sketchfab URL | Destination |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Stratocaster | Worn out vintage Fender Stratocaster guitar (`kiksart`) | CC-BY 4.0 | GLB | `https://sketchfab.com/3d-models/91ed22c58f104313817197db7ff7962f` | `tools/vendor/sketchfab_ccby/` |
| Telecaster | Telecaster (`pibanezl`) | CC-BY 4.0 | GLB | `https://sketchfab.com/3d-models/9d01bbce096e4c91a56cb052091e8498` | `tools/vendor/sketchfab_ccby/` |
| Les Paul | Guitar: Gibson Les Paul Standard (`Jonas Schramme`) | CC-BY 4.0 | GLB | `https://sketchfab.com/3d-models/d75216a52ff14a56aa40b6fec844ecd2` | `tools/vendor/sketchfab_ccby/` |
| Flying V | Flying V Electric Guitar | CC-BY 4.0 | GLB | `https://sketchfab.com/3d-models/8d946a3a7f0f4b69a219366792485b0d` | `tools/vendor/sketchfab_ccby/` |
| Acoustic | DD Acoustic Guitar (`piscopancer`) | CC-BY 4.0 | GLB | `https://sketchfab.com/3d-models/4eeb8f55c0de4521af948a343094baa4` | `tools/vendor/sketchfab_ccby/` |
