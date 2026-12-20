# Architecture — String Theory: Thermal Frontiers (Phase 1)

## Design Principle
> The **Python thermodynamic engine** is the source of truth, **Godot 4** is the native first-person 3D laboratory/world, and **missions** turn the physics into interactive engineering challenges.

```
[Godot 4.8 (Compatibility Renderer)]
   ├── First-person controller, neighborhood, doors, shopkeeper dialogue
   ├── Accurate-proportion procedural guitars (Phase 1; Blender GLB upgrades later)
   └── scripts/thermo_client.gd  ── HTTP/JSON (127.0.0.1:8765) ──►
                                                        [python_lab/thermo_engine/server.py]
                                                           ├── model.py     (V18 thermal + tension kernel)
                                                           └── materials.py (specs, protocols, missions)
[python_lab/standalone_lab.py] ── direct import ───────────┘
   └── Interactive matplotlib GUI (sliders, protocols, A/B compare, conservation check)
```

## Native campus experiments

`ThermalLabPanel` uses the existing guitar tuner viewport and sends guitar actions to `POST /campaign/guitar`. `GuitarExperiment` in `python_lab/thermo_engine/campaign.py` owns the experiment phases, samples, timing, parts and grading. It calls the same V18 guitar model as the existing tuner and chamber. The lab rig is separate from the Mission 2 and apartment telemetry rigs.

`mount` starts an experiment for the owned instrument and returns a session ID. Commands carry that ID. Python returns the measured state, prerequisite status and report. The Godot save stores the completed results, with the world taking care of carrying the guitar and station unlocks.

## Why Local HTTP/JSON (No Plugins)
- Zero GDExtension/plugin dependencies; works cleanly with Godot 4.8 `HTTPRequest` and Python stdlib `http.server`.
- Keeps thermodynamic calculations strictly decoupled from rendering (AME 310 §5).
- Allows standalone testing (`test_thermo_engine.py`), CLI/notebook reuse, and report plotting without running Godot.

## API Endpoints (`127.0.0.1:8765`)
- `GET  /health` — status, engine version, active state summary.
- `GET  /catalog` — materials, bodies, bridges, nuts, tuners, gauges, protocols, missions.
- `POST /simulate` — run a full protocol or custom phase list (`gear`, `design`, `protocol`, `dt`), returns summary + downsampled trace + `energy_residual` + `entropy`.
- `POST /compare` — run two configurations (A vs B) on the same protocol and return side-by-side deltas.
- `POST /step` — advance a live stateful chamber rig (`env_temp`, `h`, `radiation`, `dt`) for real-time Godot interaction.
- `POST /reset` — reset the live stateful rig.

## Milestones
- **Milestone 1 (This Phase):** Git baseline, `.venv`, docs audit, Python V18 engine + validation tests + HTTP server, standalone matplotlib lab, Godot 4 Compatibility project, first-person controller, neighborhood (apartment, sidewalk, guitar store), working doors, shopkeeper dialogue, live thermal bench connected to Python.
- **Milestone 2:** Blender-authored hero guitar & shop/apartment props, richer PBR textures, audio pluck/tuner synthesis (pitch follows Python `freq`).
- **Milestone 3:** Full 9-mission campaign progression, in-world thermal chamber & orbital test wing, diegetic 3D oscilloscope/telemetry plots, save slots.
- **Milestone 4:** AME 310 technical report, 5+ parameter investigations, validation figures, presentation polish.
