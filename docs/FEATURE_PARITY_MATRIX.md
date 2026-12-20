# Feature-Parity Matrix: Legacy HTML Game → Native Godot 4

Compares *String Theory: Thermal Tuning Academy* (`String_Theory_Academy_v1.4_Tuner_Stability.html`, V18) with *String Theory: Thermal Frontiers* (Godot 4.8 + Python 3.15).

| Legacy HTML Feature | Status in Godot 4 | Target Implementation (This Milestone & Roadmap) |
|---|---|---|
| **V18 Coupled Thermal & Tension Kernel** | **Preserved** | Exact Python port in `python_lab/thermo_engine/model.py` (`±500¢` limit, floating-bridge coupling, 1st/2nd law checks). |
| **Standalone Scientific Sandbox & A/B Compare** | **Preserved** | `python_lab/standalone_lab.py` (interactive Matplotlib lab) + `/simulate` & `/compare` API endpoints. |
| **Character Customization** | **Preserved + Improved** | Live 3D rotating character preview in `character_creator.gd`; upgrading to articulated rigged human GLBs with idle/walk/talk/head-track. |
| **NPC Instructors & Dialogue (`Dr. Penkova`, `Andrew`, etc.)** | **Preserved + Improved** | Replaced placeholder sphere/box NPCs with articulated stylized human meshes, natural idle/talk gestures, and step-by-step guided lessons. |
| **Guitar Inspection & Spec Comparison** | **Improved** | Full-framing 3D inspect + store showroom (`Thermal Fret & Luthiery`) with 5 sculpted electric guitars + acoustics + live pluck audio. |
| **Physical 6-String Tuner (`pegBoard`)** | **Restored & Improved** | Upgrading from button-only to direct 3D raycast interaction: orbit/zoom to headstock, click-drag 3D pegs, pluck/vibrate 3D strings, scroll/keys + optional accessibility buttons. |
| **Live Acoustic Oscilloscope (`scopeCanvas`)** | **Restored (M2)** | Real-time Godot waveform draw comparing actual $f(t)$ (gold) vs target $f_0(t)$ (dashed cyan) in the Tuner Workbench. |
| **Guided Mission Steps & Prediction Prompts** | **Restored (M2)** | Interactive sequence: Meet Dr. Penkova → Place guitar → Pluck & observe → Predict $F \uparrow \Rightarrow f \uparrow$ → Physical tuning → Equation & Debrief. |
| **Mathematical Notation (`MathText` / LaTeX)** | **Restored & Improved** | Pre-rendered transparent high-DPI PNG equations via Python Matplotlib MathText (`godot_project/assets/equations/`) with variable definitions, SI units, assumptions, and live variable highlighting. |
| **Thermodynamic & Mechanical Telemetry** | **Restored (Experiment-Only)** | Hidden during exploration; shown cleanly inside Tuning Workbench ($F$, $\mu$, $L$, $f$, $f_0$, cents) and thermal stations ($T_s$, $T_n$, $Q$, $S_{\text{gen}}$). |
| **Research Notebook & Mission Debriefs** | **Restored (M2)** | Structured post-mission debrief + saved research notes summarizing findings, assumptions, and bridge to upcoming thermal labs. |
| **World Exploration & Locations** | **Significantly Improved** | Replaced flat 2D/canvas rooms with walkable SoCal university district (Apartment, Guitar Store, University Teaching Studio, walk-in M3–M9 campus lab shells). |
| **Cryo / Heat / Transient / Concert / Radiation / Alloy / Orbital Stations (M3–M9)** | **Playable** | Seven experiments across four walk-in labs. Carry your own guitar, mount it, interact with its parts and record Python measurements in the notebook. |
| **Thermal Vision Heat Map (`[F]`) & Transient Graphs** | **Graph implemented** | Godot traces the selected string and neck. The area heat map remains in the legacy reference. |
