# String Theory: Thermal Frontiers

Native **Godot 4.8** (Compatibility renderer) first-person educational adventure powered by a decoupled **Python 3.15** thermodynamic simulation engine (USC AME 310).

## Preserved Source Files
- `String_Theory_Academy_v1.4_Tuner_Stability.html` (original HTML game, unchanged)
- `Advanced Interactive Projects.pdf` (AME 310 assignment PDF, unchanged)

## Project Structure
- `docs/` — Audit of legacy game + AME 310 requirements (`AUDIT_AND_REQUIREMENTS.md`) and architecture (`ARCHITECTURE.md`).
- `python_lab/` — Python V18 thermal & thermo-elastic engine (`thermo_engine/`), HTTP/JSON server (`server.py`), standalone interactive matplotlib lab (`standalone_lab.py`), and validation tests (`test_thermo_engine.py`).
- `godot_project/` — Native Godot 4.8 project (Compatibility renderer) with first-person movement, playable neighborhood (apartment, sidewalk, guitar store), working hinged doors, shopkeeper dialogue, procedural guitars, and live Python bridge.

## Launch Instructions
1. **Single-Click Windows Launcher (Recommended):**
   Double-click `Play_String_Theory.bat` (or run `.\Play_String_Theory.bat`). Install Python and Godot 4.8 first. If Godot is outside `PATH`, set `STRING_THEORY_GODOT` to the executable. The launcher imports a fresh project, starts the Python server, opens the game, and stops the server if it started it.
2. **Standalone Interactive Python Lab** (optional):
   ```powershell
   .\start_standalone_lab.ps1
   ```
3. **Run Validation Tests**:
   ```powershell
   python -m unittest discover -s python_lab -v
   ```

## Controls (Godot 4)
- `WASD` — Move
- `Shift` — Sprint
- `Space` — Jump
- `Mouse` — Look (`Left Click` to capture, `Esc` to pause / release)
- `E` — Interact (open/close doors, talk to shopkeeper, inspect/buy guitars, use stand/desk)
- `M` — Toggle Minimap


## Thermal campaign

After Mission 2, lift your guitar from the Teaching Studio cradle and follow the campus waypoint. Press **E** at a marked bench to mount it. Click strings to pluck, click the indicated part to sample or fit it, and drag pegs to retune. Right-drag to orbit and use the wheel to zoom. Use the camera buttons above the guitar to frame the headstock or bridge. The mission panel highlights the next action and leaves the current camera view in place. **N** opens the Research Notebook, and **Esc** lifts the guitar from the lab so you can carry it to the next station.

For the mission sequence, experiment conditions, save behavior and Antigravity handoff, see [World & Missions](docs/WORLD_AND_MISSIONS.md). The starting checkpoint for this campaign is `e8d0186` plus the supplied Antigravity working files, recorded together at `12b7714`.
