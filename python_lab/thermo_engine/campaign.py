"""Stateful guitar experiments for the Godot campaign (M3–M9)."""

from __future__ import annotations

from copy import deepcopy
import math
from typing import Any
from uuid import uuid4

from .model import (
    Environment,
    advance_rig,
    create_rig,
    drift_now,
    evaluate_rig,
    is_floating_bridge,
    retune_rig,
    rig_snapshot,
    thermal_balance,
)

# Phase tuples are wall/air temperature (°C), h (W/(m²·K)), radiation, simulated seconds.
MISSION_LABS: dict[int, dict[str, Any]] = {
    3: {
        "title": "Frozen Guitar Recovery", "start": -10, "rate": 9,
        "phases": [(20, 12, False, 75)], "expose": "Move cold guitar into 20 °C air",
        "brief": "Pluck the guitar in its cold state. Move it into room air, then compare the outer strings and neck with the cold reading.",
        "question": "Why do the strings and neck recover at different rates?",
        "choices": ["Their heat capacities and exposed areas differ", "The tuning keys add heat on their own", "All guitar parts warm at the same rate"],
        "correct": 0, "lesson": "The thin string responds faster because its thermal mass is small relative to its exposed surface.",
        "listen": [0, 5], "probe": True,
    },
    4: {
        "title": "Heat Chamber Energy Audit", "start": 20, "rate": 14,
        "phases": [(50, 45, False, 165)], "expose": "Expose guitar to 50 °C air",
        "brief": "Pluck a baseline note, warm the guitar and compare the heat input with its stored energy. Once the strings reach 45 °C, hold the measurement and retune them.",
        "question": "What should the heat input equal for this modeled guitar?",
        "choices": ["The change in pitch in cents", "The sum of C × ΔT for the neck and six strings", "The change in string tension in newtons"],
        "correct": 1, "lesson": "During exposure the model does no mechanical work at the boundary. Integrated heat equals the sum of the thermal energy changes.",
        "listen": [5], "tune": True,
    },
    5: {
        "title": "Rapid Thermal Transient", "start": -5, "rate": 8,
        "phases": [(35, 60, False, 40), (20, 12, False, 45)],
        "phase_names": ["Warm fan blast", "Return to still room air"],
        "expose": "Send guitar through the airflow cycle",
        "brief": "Put the cold guitar in a short fan blast, then return it to still room air. Compare its worst drift during the cycle with a plucked note at the end.",
        "question": "Why can the final note hide the worst detuning during the test?",
        "choices": ["The final note records every temperature", "Airflow changes the guitar's scale length directly", "Strings can warm and cool faster than the neck"],
        "correct": 2, "lesson": "The temperature difference between each string and the neck changes throughout the test. Peak drift captures the transient.",
        "listen": [0, 5], "probe": True,
    },
    6: {
        "title": "Live Concert Emergency", "start": 20, "rate": 1,
        "phases": [(42, 50, True, 75)], "expose": "Bring up the stage lights · 75 seconds",
        "brief": "Pluck a sound-check note. Start the spotlight exposure, then turn the guitar's tuners while the strings and neck heat up. Get all six within ±4 cents before the encore.",
        "question": "Why can a note you just tuned move again under stage lights?",
        "choices": ["A string stops expanding when you tighten it", "Heating and expansion keep changing tension", "The target concert pitch is increasing"],
        "correct": 1, "lesson": "Retuning corrects the current tension. Ongoing convection and radiation can move pitch again.",
        "listen": [], "concert": True,
    },
    7: {
        "title": "Radiation in a Vacuum", "start": -15, "rate": 16,
        "phases": [(60, 0, False, 240)], "expose": "Run vacuum trial with shutter closed",
        "brief": "Mount the same guitar for two trials in vacuum. Pluck it, run the closed-shutter control, then open the radiant shutter and compare the temperatures and pitch.",
        "question": "How did the guitar gain heat when h = 0?",
        "choices": ["Convection from hot air inside the vacuum", "Friction in stationary tuning pegs", "Radiant exchange with warmer chamber walls"],
        "correct": 2, "lesson": "With h = 0, the model has no convective input. Opening the shutter enables radiation, which depends on absolute temperature to the fourth power.",
        "listen": [0], "probe": True, "compare": "shutter", "candidate": "Open radiant shutter & repeat",
    },
    8: {
        "title": "String Alloy A/B Test", "start": 20, "rate": 14,
        "phases": [(45, 40, False, 135)], "expose": "Run nickel-steel reference trial",
        "brief": "Pluck the nickel-steel reference set, then run a matched exposure. Fit a titanium or Invar set to the same guitar and repeat the exact test.",
        "question": "What makes this a fair string-alloy comparison?",
        "choices": ["Same guitar, gauge, bridge and exposure", "Different gauge and airflow for each set", "Tune one set halfway through the test"],
        "correct": 0, "lesson": "Changing only alloy isolates its combined effect on expansion, stiffness and thermal response.",
        "listen": [5], "compare": "alloy", "candidate": "Run matched trial with fitted strings",
        "parts": [("titanium", "Titanium-core set"), ("invar", "Invar-36 core set")],
    },
    9: {
        "title": "Passive Stability & Orbital Synthesis", "start": 20, "rate": 12,
        "phases": [(45, 45, False, 80), (-15, 0, True, 65), (55, 0, True, 70), (20, 55, True, 65)],
        "phase_names": ["45 °C bench screening", "Eclipse · −15 °C wall", "Solar flash · +55 °C wall", "Airlock re-entry · 20 °C air"],
        "expose": "Run stock bridge through the bench and flight profile",
        "brief": "Test your guitar with its stock response. Choose a passive saddle setup, fit it at the bridge and repeat the same bench screen and three flight legs without retuning.",
        "question": "Why grade the whole flight by peak drift?",
        "choices": ["The last reading is always the worst", "A good final reading can hide a large pitch excursion", "Peak drift measures average room temperature"],
        "correct": 1, "lesson": "A passive mechanism reacts without a tuning motor. Compare the worst excursion over the flight as well as final pitch.",
        "listen": [0, 5], "compare": "bridge", "candidate": "Repeat bench screen and three flight legs",
        "parts": [("compliance", "Soft flexure saddle"), ("dual", "Differential thermal linkage"),
                  ("bimetal", "Neck-linked bimetal lever")],
    },
}


class GuitarExperiment:
    """Own one isolated trial. Godot sends actions, then renders this measured state."""

    def __init__(self, mission_id: int, gear: dict[str, Any]) -> None:
        if mission_id not in MISSION_LABS:
            raise ValueError("Unknown campus mission.")
        self.token = uuid4().hex
        self.id = mission_id
        self.lab = MISSION_LABS[mission_id]
        self.owned_gear = deepcopy(gear)
        self.gear = deepcopy(gear)
        if self.lab.get("compare") == "alloy":
            self.gear["str_mat"] = "nickel_steel"
        self.design: dict[str, Any] = {}
        self.stage = "inspect"
        self.trial = 0
        self.part = ""
        self.phases = list(self.lab["phases"])
        self.rig = self._fresh_rig()
        self.env = Environment(self.lab["start"], 0, False)
        self.phase = 0
        self.phase_time = 0.0
        self.phase_log: list[dict[str, Any]] = []
        self.phase_peak = 0.0
        self.flight_peak = 0.0
        self.reference: dict[str, Any] = {}
        self.reference_waves: list[dict[str, Any]] = []
        self.report: dict[str, Any] = {}
        self.notes: set[int] = set()
        self.probe_taken = False
        self.message = ""
        self.baseline = self._measure()

    def _fresh_rig(self):
        return create_rig(self.gear, self.design, initial=self.lab["start"], detune=self.id == 6)

    def _measure(self) -> dict[str, Any]:
        state = rig_snapshot(self.rig, self.env)
        return {
            "neck": state["neck"], "strings_temp": state["strings_temp"],
            "cents": state["strings_cents"], "heat": state["heat"],
            "energy": round(thermal_balance(self.rig), 4), "residual": state["energy_residual"],
            "entropy": state["entropy"], "peak": state["peak"], "drift": state["drift"],
            "flight_peak": round(self.flight_peak, 4),
        }

    def _phase_name(self, index: int) -> str:
        names = self.lab.get("phase_names", [])
        if index < len(names):
            return names[index]
        return self.lab["expose"] if self.trial == 0 else self.lab["candidate"]

    def _set_environment(self) -> None:
        temp, h, radiation, _ = self.phases[self.phase]
        self.env = Environment(temp, h, radiation)

    def _start(self) -> None:
        if self.stage == "inspect" and not self.notes:
            self.message = "Pluck a string on the guitar to take the baseline reading first."
            return
        if self.stage not in {"inspect", "prepare"} or (self.stage == "prepare" and self.lab.get("parts") and not self.part):
            return
        if self.stage == "prepare":
            self.trial = 1
            self.rig = self._fresh_rig()
            if self.lab.get("compare") == "shutter":
                self.phases[0] = (60, 0, True, 240)
        self.phase = 0
        self.phase_time = 0.0
        self.phase_log = []
        self.phase_peak = 0.0
        self.flight_peak = 0.0
        self.notes.clear()
        self.probe_taken = False
        self.stage = "running"
        self._set_environment()

    def _running(self, wall_seconds: float) -> None:
        if self.stage != "running":
            return
        budget = max(0.0, min(2.0, wall_seconds)) * self.lab["rate"]
        while budget > 1e-6 and self.stage == "running":
            limit = self.phases[self.phase][3]
            dt = min(0.5, budget, limit - self.phase_time)
            advance_rig(self.rig, self.env, dt)
            self.phase_time += dt
            budget -= dt
            error = drift_now(self.rig)
            self.phase_peak = max(self.phase_peak, error)
            if self.id == 9 and self.phase > 0:
                self.flight_peak = max(self.flight_peak, error)
            if self.id == 6 and self.rig.time >= 12.0 and error <= 4.0:
                self._end_trial()
            elif self.id == 4 and min(s.temp for s in self.rig.strings) >= 45:
                self._end_trial()
            elif self.phase_time >= limit - 1e-6:
                self.phase_log.append({"name": self._phase_name(self.phase),
                                       "peak": round(self.phase_peak, 2), "end": self._measure()})
                if self.phase + 1 == len(self.phases):
                    if self.id == 6:
                        self.stage = "failed"
                    else:
                        self._end_trial()
                else:
                    self.phase += 1
                    self.phase_time = 0.0
                    self.phase_peak = 0.0
                    self._set_environment()

    def _end_trial(self) -> None:
        if self.lab.get("compare") and self.trial == 0:
            self.reference = self._measure()
            self.reference_waves = deepcopy(self.phase_log)
            self.stage = "prepare"
            return
        self.report = self._measure()
        if self.id == 9 and self.improvement() < 20.0:
            self.stage = "revise"
        else:
            self.stage = "tune" if self.lab.get("tune") and drift_now(self.rig) > 4.0 else "review"

    def improvement(self) -> float:
        key = "flight_peak" if self.id == 9 else "peak"
        peak = float(self.reference.get(key, 0))
        return 100 * (peak - float(self.report.get(key, 0))) / peak if peak > 1e-8 else 0.0

    def _install(self, part: str, adjustment: float) -> None:
        if self.stage not in {"prepare", "revise"} or part not in dict(self.lab.get("parts", [])):
            return
        self.part = part
        self.stage = "prepare"
        if self.id == 8:
            self.gear["str_mat"] = part
        elif self.id == 9:
            # Hold the owned guitar and its hardware constant. Compare passive add-ons.
            # Flexure uses an effective stiffness (N/mm); thermal linkages use gain (%).
            span = max(0.0, min(1.0, adjustment))
            self.design = {
                "mode": part, "spring": 1.0 + 11.0 * span, "ratio": 4.0,
                "alpha": 18.0, "gain": 60.0 + 80.0 * span,
                "limit": 2.0, "lag": 0.5,
            }
        self.message = dict(self.lab["parts"])[part] + " fitted to the trial guitar."

    def _observed(self) -> bool:
        return set(self.lab["listen"]).issubset(self.notes) and (not self.lab.get("probe") or self.probe_taken)

    def _tune(self, index: int, delta: float) -> None:
        if self.stage != "tune" and not (self.id == 6 and self.stage == "running"):
            return
        retune_rig(self.rig, index, delta)
        if abs(self.rig.strings[index].cents) >= 499.9:
            self.message = "Tuning safeguard reached: ±500 cents."
        if self.stage == "tune" and drift_now(self.rig) <= 4.0:
            self.stage = "review"

    def act(self, command: dict[str, Any]) -> None:
        action = command.get("action")
        if self.stage == "complete":
            return
        self.message = ""
        if action == "start":
            self._start()
        elif action == "step":
            dt = float(command.get("seconds", 0))
            if math.isfinite(dt):
                self._running(dt)
        elif action == "pluck":
            if self.stage in {"inspect", "review"}:
                self.notes.add(max(0, min(5, int(command["index"]))))
        elif action == "probe":
            if self.stage == "review":
                self.probe_taken = True
        elif action == "retune":
            self._tune(max(0, min(5, int(command["index"]))), float(command["cents"]))
        elif action == "unclamp" and self.id in {4, 6} and self.stage in {"inspect", "running", "tune"}:
            if not self.rig.gear["bridge"]["has_fine_tuners"]:
                self.rig.gear["nut_locked"] = False
                evaluate_rig(self.rig, 0.0)
        elif action == "install":
            adjustment = float(command.get("adjustment", .5))
            self._install(str(command.get("part", "")), adjustment if math.isfinite(adjustment) else .5)
        elif action == "answer" and self.stage == "review" and self._observed():
            if int(command.get("choice", -1)) == self.lab["correct"]:
                self.stage = "complete"
            else:
                self.message = "Try another explanation using the readings from the guitar."
        elif action == "retry" and self.stage == "failed":
            token = self.token
            self.__init__(self.id, self.owned_gear)
            self.token = token

    def output(self) -> dict[str, Any]:
        data = self._measure()
        rows = [
            {"idx": s.idx, "note": s.note, "f0": round(s.f0, 4), "freq": round(s.freq, 4),
             "cents": round(s.cents, 4), "tension": round(s.tension, 3), "mu0": round(s.mu0, 8),
             "L0": round(self.rig.L0, 5), "in_tune": abs(s.cents) <= 4.0}
            for s in self.rig.strings
        ]
        record = {}
        if self.stage == "complete":
            record = {
                "title": self.lab["title"], "peak": self.report["peak"], "end": data["drift"],
                "lesson": self.lab["lesson"], "heat": self.report["heat"],
                "residual": self.report["residual"],
            }
            if self.reference:
                record["reference_peak"] = self.reference["peak"]
                record["change_pct"] = round(self.improvement(), 1)
            if self.id == 9:
                record["flight_peak"] = self.report["flight_peak"]
                record["flight_distinction"] = self.report["flight_peak"] <= 10 and self.improvement() >= 50
                record["bench_distinction"] = bool(self.phase_log and self.phase_log[0]["peak"] <= 8)
        gear = self.rig.gear
        bridge = gear["bridge"]
        return {
            **data, "session": self.token, "mission": self.id, "title": self.lab["title"],
            "brief": self.lab["brief"], "stage": self.stage, "trial": self.trial,
            "time": round(self.rig.time, 2), "time_left": max(0, math.ceil(75 - self.rig.time)) if self.id == 6 else None,
            "phase": self._phase_name(self.phase), "phase_time": round(self.phase_time, 2),
            "phase_duration": self.phases[self.phase][3], "phase_log": self.phase_log,
            "reference": self.reference, "reference_phases": self.reference_waves,
            "baseline": self.baseline, "report": self.report, "record": record,
            "air": self.env.temp, "h": self.env.h, "radiation": self.env.radiation,
            "ambient_live": self.stage == "running",
            "alloy": gear["str_mat"]["name"], "alloy_id": gear["str_mat"]["id"], "cte": gear["str_mat"]["alpha"],
            "neck_cte": gear["neck"]["alpha"], "saddle_mm": round(max(abs(s.travel + s.spring_travel) for s in self.rig.strings) * 1000, 3),
            "strings": rows, "all_in_tune": all(s["in_tune"] for s in rows),
            "floating_bridge": is_floating_bridge(self.rig),
            "bridge_float_m": round(self.rig.bridge_float, 8),
            "fine_tuners": bridge["has_fine_tuners"],
            "nut_clamped": gear["nut"]["has_lock"] and gear.get("nut_locked", True),
            "can_tune": self.stage == "tune" or (self.id == 6 and self.stage == "running"),
            "can_start": (self.stage == "inspect" and bool(self.notes))
                         or (self.stage == "prepare" and (not self.lab.get("parts") or bool(self.part))),
            "action_text": self.lab.get("candidate", self.lab["expose"])
                           if self.stage == "prepare" else self.lab["expose"],
            "choices": self.lab["choices"], "question": self.lab["question"],
            "parts": self.lab.get("parts", []), "part": self.part,
            "requested_samples": self.lab["listen"], "samples": sorted(self.notes),
            "probe_required": self.lab.get("probe", False), "probe_taken": self.probe_taken,
            "can_answer": self.stage == "review" and self._observed(),
            "improvement": round(self.improvement(), 1),
            "lesson": self.lab["lesson"], "message": self.message,
        }
