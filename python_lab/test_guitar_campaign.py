"""Regression tests for experimental gates and measured campaign results."""

import unittest

from thermo_engine.campaign import GuitarExperiment
from thermo_engine.model import drift_now


def start_from_pluck(experiment: GuitarExperiment) -> None:
    experiment.act({"action": "start"})
    if experiment.stage != "inspect":
        raise AssertionError("The baseline requires a physical pluck.")
    experiment.act({"action": "pluck", "index": 0})
    experiment.act({"action": "start"})


def run_exposure(experiment: GuitarExperiment) -> None:
    for _ in range(180):
        if experiment.stage != "running":
            return
        experiment.act({"action": "step", "seconds": 2.0})
    raise AssertionError("Exposure did not reach an end state.")


def tune_current_guitar(experiment: GuitarExperiment) -> None:
    for _ in range(16):
        for string in experiment.rig.strings:
            if abs(string.cents) > 1:
                experiment.act({"action": "retune", "index": string.idx, "cents": -string.cents})
        if experiment.stage == "review":
            return
        if experiment.stage == "running":
            experiment.act({"action": "step", "seconds": 1.0})
    raise AssertionError(f"Tuning never stabilized: {drift_now(experiment.rig):.2f}¢")


def log_measurements(experiment: GuitarExperiment) -> dict:
    for index in experiment.lab["listen"]:
        experiment.act({"action": "pluck", "index": index})
    if experiment.lab.get("probe"):
        experiment.act({"action": "probe"})
    experiment.act({"action": "answer", "choice": (experiment.lab["correct"] + 1) % 3})
    if experiment.stage != "review":
        raise AssertionError("Incorrect conclusions cannot finish a lab.")
    experiment.act({"action": "answer", "choice": experiment.lab["correct"]})
    return experiment.output()["record"]


class GuitarCampaignTest(unittest.TestCase):
    def test_recovery_requires_neck_and_two_string_measurements(self):
        experiment = GuitarExperiment(3, {})
        start_from_pluck(experiment)
        run_exposure(experiment)
        experiment.act({"action": "answer", "choice": 0})
        self.assertEqual(experiment.stage, "review")
        self.assertGreater(experiment.rig.strings[0].temp, experiment.rig.neck_temp)
        self.assertTrue(log_measurements(experiment))

    def test_heat_audit_and_tuning_work_on_owned_and_locking_setups(self):
        for gear in [{}, {"body": "strat", "bridge": "trem"},
                     {"body": "tele", "bridge": "hardtail", "nut": "locking_nut"}]:
            with self.subTest(gear=gear):
                experiment = GuitarExperiment(4, gear)
                start_from_pluck(experiment)
                before = experiment.rig.strings[0].cents
                experiment.act({"action": "retune", "index": 0, "cents": 100})
                self.assertEqual(experiment.rig.strings[0].cents, before)
                run_exposure(experiment)
                self.assertEqual(experiment.stage, "tune")
                self.assertGreaterEqual(min(s.temp for s in experiment.rig.strings), 45)
                if gear.get("nut"):
                    experiment.act({"action": "unclamp"})
                tune_current_guitar(experiment)
                record = log_measurements(experiment)
                self.assertLess(abs(record["residual"]), 1e-6)
                self.assertGreater(record["heat"], 0)
                self.assertLessEqual(record["end"], 4)

    def test_two_transient_legs_store_peaks(self):
        experiment = GuitarExperiment(5, {})
        start_from_pluck(experiment)
        run_exposure(experiment)
        self.assertEqual(len(experiment.phase_log), 2)
        self.assertGreater(experiment.report["peak"], experiment.report["drift"])
        self.assertTrue(log_measurements(experiment))

    def test_encore_deadline_retry_and_actual_retuning(self):
        experiment = GuitarExperiment(6, {})
        start_from_pluck(experiment)
        run_exposure(experiment)
        self.assertEqual(experiment.stage, "failed")
        token = experiment.token
        experiment.act({"action": "retry"})
        self.assertEqual(experiment.token, token)
        start_from_pluck(experiment)
        tune_current_guitar(experiment)
        self.assertLess(experiment.rig.time, 75)
        self.assertTrue(log_measurements(experiment))

    def test_matched_vacuum_shutter_trials(self):
        experiment = GuitarExperiment(7, {})
        start_from_pluck(experiment)
        run_exposure(experiment)
        self.assertEqual(experiment.reference["heat"], 0)
        experiment.act({"action": "start"})
        run_exposure(experiment)
        self.assertEqual(experiment.env.h, 0)
        self.assertGreater(experiment.report["heat"], 0)
        self.assertTrue(log_measurements(experiment))

    def test_alloy_swap_holds_the_owned_configuration_constant(self):
        experiment = GuitarExperiment(8, {"gauge": "11-52", "str_mat": "stainless", "bridge": "trem"})
        start_from_pluck(experiment)
        run_exposure(experiment)
        self.assertEqual(experiment.rig.gear["str_mat"]["id"], "nickel_steel")
        experiment.act({"action": "install", "part": "invar"})
        experiment.act({"action": "start"})
        run_exposure(experiment)
        self.assertEqual(experiment.rig.gear["str_mat"]["id"], "invar")
        self.assertEqual(experiment.rig.gear["bridge"]["id"], "trem")
        self.assertEqual(experiment.rig.gear["gauge"]["id"], "11-52")
        self.assertEqual(experiment.owned_gear["str_mat"], "stainless")
        self.assertGreater(log_measurements(experiment)["change_pct"], 0)

    def test_orbital_trial_checks_candidate_against_four_matched_legs(self):
        experiment = GuitarExperiment(9, {})
        start_from_pluck(experiment)
        run_exposure(experiment)
        experiment.act({"action": "install", "part": "bimetal", "adjustment": .2})
        experiment.act({"action": "start"})
        run_exposure(experiment)
        self.assertEqual(experiment.stage, "revise")
        experiment.act({"action": "install", "part": "compliance", "adjustment": .2})
        experiment.act({"action": "start"})
        run_exposure(experiment)
        self.assertEqual(len(experiment.phase_log), 4)
        self.assertEqual(len(experiment.reference_waves), 4)
        self.assertTrue(log_measurements(experiment)["flight_distinction"])
