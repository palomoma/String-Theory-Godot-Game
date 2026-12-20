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
