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
1. **Start the Python Thermo Server** (Terminal 1):
   ```powershell
   .\start_python_server.ps1
   ```
2. **Launch Godot 4 Playable Neighborhood** (Terminal 2):
   ```powershell
   .\start_godot.ps1
   ```
3. **Standalone Interactive Python Lab** (optional, independent of Godot):
   ```powershell
   .\start_standalone_lab.ps1
   ```
4. **Run Validation Tests**:
   ```powershell
   .\.venv\Scripts\python.exe -m unittest discover -s python_lab -v
   ```

## Controls (Godot 4)
- `WASD` — Move
- `Shift` — Sprint
- `Space` — Jump
- `Mouse` — Look (`Esc` to release/recapture cursor)
- `E` — Interact (open/close doors, talk to shopkeeper, inspect guitars/bench)
- `T` — Cycle Thermal Chamber mode (`Room 20°C`, `Desert +45°C`, `Cryo -10°C`, `Vacuum +60°C Rad`)
- `R` — Reset Thermal Chamber rig to `20°C`
