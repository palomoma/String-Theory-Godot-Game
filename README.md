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
   Double-click `Play_String_Theory.bat` (or run `.\Play_String_Theory.bat`). It automatically starts the Python thermodynamic server, waits until `/health` is ready, launches Godot 4, and cleanly shuts down the server when you exit.
2. **Standalone Interactive Python Lab** (optional):
   ```powershell
   .\start_standalone_lab.ps1
   ```
3. **Run Validation Tests**:
   ```powershell
   .\.venv\Scripts\python.exe -m unittest discover -s python_lab -v
   ```

## Controls (Godot 4)
- `WASD` — Move
- `Shift` — Sprint
- `Space` — Jump
- `Mouse` — Look (`Left Click` to capture, `Esc` to pause / release)
- `E` — Interact (open/close doors, talk to shopkeeper, inspect/buy guitars, use stand/desk)
- `M` — Toggle Minimap
