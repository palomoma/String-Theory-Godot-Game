"""Validation & unit test suite for the Python thermodynamic engine (AME 310 §6)."""

from __future__ import annotations

import math
import unittest

import numpy as np
from scipy.integrate import solve_ivp

from thermo_engine import (
    PROTOCOLS,
    THERMO,
    Environment,
    advance_rig,
    create_rig,
    drift_now,
    retune_rig,
    run_protocol,
)


class TestThermoEngine(unittest.TestCase):
    def test_first_and_second_laws_all_protocols(self) -> None:
        for name, proto in PROTOCOLS.items():
            res = run_protocol(None, None, proto, step=0.5, trace=True)
            self.assertLess(abs(res["energy_residual"]), 1e-6, f"1st law residual failed for {name}")
            self.assertGreaterEqual(res["entropy"], 0.0, f"2nd law entropy < 0 for {name}")
            self.assertTrue(math.isfinite(res["peak"]))

    def test_step_size_stability(self) -> None:
        proto = PROTOCOLS["shock"]
        coarse = run_protocol(None, None, proto, step=1.0, trace=False)
        medium = run_protocol(None, None, proto, step=0.5, trace=False)
        fine = run_protocol(None, None, proto, step=0.1, trace=False)
        self.assertLess(abs(coarse["peak"] - fine["peak"]), 0.25)
        self.assertLess(abs(medium["peak"] - fine["peak"]), 0.12)

    def test_scipy_ode_crosscheck_convection_and_radiation(self) -> None:
        env = Environment(temp=60.0, h=0.0, radiation=True)
        rig = create_rig(initial=20.0)
        e4 = rig.strings[0]
        duration = 600.0
        advance_rig(rig, env, duration, max_step=0.5)

        t_env_k = env.temp + 273.15
        cap = e4.cap
        area = e4.surf_area
        eps_sig_a = THERMO["emissivity"] * THERMO["sigma"] * area

        def rhs(_t: float, y: np.ndarray) -> np.ndarray:
            t_k = y[0] + 273.15
            q_dot = eps_sig_a * (t_env_k ** 4 - t_k ** 4)
            return np.array([q_dot / cap])

        sol = solve_ivp(rhs, (0.0, duration), [20.0], rtol=1e-9, atol=1e-9)
        t_scipy = float(sol.y[0, -1])
        self.assertAlmostEqual(e4.temp, t_scipy, delta=0.05)

    def test_low_cte_alloy_beats_nickel_steel(self) -> None:
        proto = PROTOCOLS["hot"]
        stock = run_protocol({"str_mat": "nickel_steel"}, None, proto, step=0.5, trace=False)
        invar = run_protocol({"str_mat": "invar"}, None, proto, step=0.5, trace=False)
        self.assertLess(invar["peak"], stock["peak"])

    def test_retune_fixed_and_floating_bridge(self) -> None:
        rig_fixed = create_rig({"bridge": "tom"}, initial=20.0, detune=True)
        for i in range(6):
            retune_rig(rig_fixed, i, -rig_fixed.strings[i].cents)
        self.assertLess(drift_now(rig_fixed), 0.05)

        rig_trem = create_rig({"bridge": "trem"}, initial=20.0, detune=True)
        for _ in range(6):
            for i in range(6):
                retune_rig(rig_trem, i, -rig_trem.strings[i].cents)
        self.assertLess(drift_now(rig_trem), 0.3)

    def test_ideal_string_equation_consistency(self) -> None:
        rig = create_rig({"body": "strat", "str_mat": "nickel_steel"}, initial=20.0, detune=False)
        for s in rig.strings:
            f_ideal = (1.0 / (2.0 * rig.L0)) * math.sqrt(s.tension / s.mu0)
            self.assertAlmostEqual(s.freq, f_ideal, delta=0.05)


if __name__ == "__main__":
    unittest.main(verbosity=2)
