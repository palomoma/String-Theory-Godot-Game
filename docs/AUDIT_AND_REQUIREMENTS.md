# Audit: Legacy HTML Game & USC AME 310 Requirements

## 1. Preserved Source Files (Read-Only)
- `String_Theory_Academy_v1.4_Tuner_Stability.html` — *String Theory: Thermal Tuning Academy* (V18 kernel).
- `Advanced Interactive Projects.pdf` — USC AME 310 Fall 2026 Project Instructions (*Interactive Based Thermodynamics Virtual Laboratory*).

## 2. Legacy Physics Kernel (V18, HTML L4812–L5056)
- **Thermal model (transient lumped capacitance):**
  - Nodes: 1 guitar neck (`C_neck = 850 J/K`, `A_neck = 0.065 m²`, internal lag `tau`) + 6 strings (`C_i = m_i c_p`, `A_i = π d_i L_0`).
  - Convection: `G_conv = h * A` (neck includes internal resistance factor `1 / (1 + G_conv * tau / C_neck)`).
  - Radiation: linearized Stefan-Boltzmann per substep, `G_rad = ε σ A (T_env + T)(T_env² + T²)` with `ε = 0.85`, `σ = 5.670374419e-8 W/(m²·K⁴)`.
  - Analytical substep update: `T_next = T + (T_env - T) * (1 - exp(-(G_conv + G_rad) dt / C))`.
  - First-law heat & balance: `Q_i = C_i (T_next - T)`, verified against `C_neck(T_neck - T_0) + Σ C_i(T_i - T_0)`.
  - Second-law entropy generation: `S_gen = max(0, C (ln(T_next/T) - ΔT/T_env))` (Kelvin).
- **Coupled thermo-elastic & acoustic model:**
  - String linear density `μ_0` (plain or wound core + 0.72 wrap factor), nominal tension `F_0 = μ_0 (2 L_0 f_0)²`, axial stiffness `EA`.
  - Strains: neck expansion `α_neck ΔT_neck`, string expansion `α_str ΔT_str`, behind-the-nut leak `slipCoeff * behindRatio * ε_str`, saddle lift, floating bridge equilibrium.
  - Pitch: `f = (1 / 2L) sqrt(F / m)`, capped at ±500 cents.
  - 7 compensator modes: `fixed`, `spring`, `compliance`, `bimetal`, `thermal`, `dual`, `feedback`.
  - Retuning (`retuneRig`): closed-form inverse strain with 24-step bisection for floating bridge coupling.
- **Materials & specs:**
  - 5 core body styles (Les Paul 24.75", Strat 25.5", EC-1000, Superstrat, Flying V), 4 necks (mahogany, maple, roasted, carbon), 4 bridges (TOM, hardtail, trem, floyd), 3 nuts (open, roller, locking), 2 tuner sets, 4 string alloys (nickel steel, stainless, titanium, Invar-36), 3 gauges (9–42, 10–46, 11–52).
- **Protocols (5):** `cold`, `hot`, `shock`, `stage`, `vacuum`.
- **Missions (9):** M1 Orientation, M2 Cryo (-10°C), M3 Heat Chamber (+50°C), M4 Rapid Transient, M5 Live Concert (75 s countdown), M6 Orbital Vacuum (`h=0`, rad ON), M7 Alloy A/B Test, M8 Passive Capstone, M9 Full Orbital Synthesis.

## 3. AME 310 PDF Requirements Mapping
| Requirement | Status / Plan |
|---|---|
| Category (Transient + integrated SSSF/chamber environment) | **Transient thermodynamic system** (lumped thermal nodes + radiation/convection) — confirm topic approval with instructor. |
| Decoupled Python physics engine | `python_lab/thermo_engine/` (pure Python/NumPy/SciPy, zero UI code). |
| Recommended libs (`numpy`, `scipy`, `matplotlib`) | Installed in `.venv` (Python 3.15.3). |
| Interactive GUI, Mission Mode, Free-Play, A/B Comparison | Native Godot 4 first-person lab (this project) + standalone `python_lab/standalone_lab.py`. |
| Real-time plots & performance feedback | Included in standalone lab; live telemetry panel in Godot 4. |
| Validation (conservation, assumptions, step stability) | Automated in `python_lab/test_thermo_engine.py` (energy residual, entropy ≥ 0, SciPy `solve_ivp` cross-check, `dt` convergence). |
| Deliverables (code, 4+ page report, 5+ investigations, plots, screenshots) | Out of scope for Phase 1; engine exports JSON traces ready for report plots. |

## 4. Known Scope Boundaries (Phase 1)
- Preserves core V18 physics and constants faithfully.
- Uses **Compatibility** renderer in Godot 4 for integrated graphics performance.
- Defers full 9-mission campaign, Blender custom hero meshes, audio synthesis, and full A/B HUD UI to later milestones.
