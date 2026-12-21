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

## Publish the 3D browser edition

The Web preset exports the same Godot project with WebGL 2. The deployment runs the existing Python simulator on the same HTTPS origin as the game. Each browser has its own active guitar rig, and its saved career stays in that browser.

1. Extract the browser handoff ZIP. In Git Bash or a terminal opened in the extracted `ThermalFrontiers` folder, push this checkout as its own branch. This preserves the existing `main` branch and release.

   ```bash
   git push https://github.com/palomoma/String-Theory-Godot-Game.git HEAD:refs/heads/browser-play
   ```

2. In the [Render dashboard](https://dashboard.render.com/), choose **New → Blueprint**, connect the GitHub repository, choose branch `browser-play`, and deploy the root `render.yaml`. The provided Dockerfile downloads the matching official Godot templates, exports the game, and serves it alongside the Python engine. The blueprint selects the free instance type.
3. Wait for a successful deploy. Open the assigned service URL in a desktop browser and start a game. Click inside the game if the browser needs a click to capture the mouse. Test plucking a string and taking a lab reading before sharing the service URL.

For a local test, install Godot 4.8 and the matching Web export templates, then run:

```bash
mkdir web_build
godot --headless --path godot_project --editor --import --quit
godot --headless --path godot_project --export-release Web ../web_build/index.html
```

Start the game and simulation together with `python_lab` on `PYTHONPATH`:

```bash
cd python_lab
python -m thermo_engine.web_server
```

Open `http://127.0.0.1:8080`. On Windows, `py -3` can be used in place of `python`.
