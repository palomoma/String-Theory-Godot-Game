"""Exact Python port of the V18 coupled thermal & thermo-elastic guitar kernel.

This module has zero UI, audio, or rendering dependencies (AME 310 §5).
"""

from __future__ import annotations

from dataclasses import dataclass, field
import math
from typing import Any

from .materials import STRING_FREQS, STRING_NOTES, resolve_gear

THERMO = {
    "reference": 20.0,
    "neck_capacity": 850.0,
    "neck_area": 0.065,
    "emissivity": 0.85,
    "sigma": 5.670374419e-8,
    "max_step": 0.5,
}

MAX_PITCH_CENTS = 500.0
MAX_PITCH_RATIO = 2.0 ** (MAX_PITCH_CENTS / 1200.0)
MIN_PITCH_RATIO = 1.0 / MAX_PITCH_RATIO
DETUNE_OFFSET_CENTS = (-22.0, 18.0, -28.0, 15.0, -19.0, 25.0)

DESIGNS: dict[str, dict[str, str]] = {
    "fixed": {"name": "Conventional fixed bridge", "kind": "Passive"},
    "spring": {"name": "Preloaded spring bridge", "kind": "Passive"},
    "compliance": {"name": "Lever and compliant flexure", "kind": "Passive"},
    "bimetal": {"name": "Neck-linked bimetal lever", "kind": "Passive"},
    "thermal": {"name": "String-linked thermal saddle", "kind": "Passive"},
    "dual": {"name": "Differential thermal linkage", "kind": "Passive"},
    "feedback": {"name": "Pitch-sensor tuning motor", "kind": "Active"},
}

BASE_DESIGN: dict[str, Any] = {
    "mode": "fixed",
    "spring": 12.0,
    "ratio": 1.6,
    "alpha": 9.0,
    "lag": 3.0,
    "gain": 100.0,
    "limit": 1.2,
    "rate": 0.15,
}

LIMITS: dict[str, tuple[float, float]] = {
    "spring": (1.0, 240.0),
    "ratio": (0.5, 4.0),
    "alpha": (-30.0, 30.0),
    "lag": (0.5, 180.0),
    "gain": (0.0, 150.0),
    "limit": (0.1, 2.0),
    "rate": (0.005, 1.0),
}


def clamp(x: float, lo: float, hi: float) -> float:
    return lo if x < lo else hi if x > hi else x


def normalize_design(raw: dict[str, Any] | None = None) -> dict[str, Any]:
    raw = raw or {}
    mode = raw.get("mode", "fixed")
    if mode not in DESIGNS:
        mode = "fixed"
    values = dict(BASE_DESIGN)
    values["mode"] = mode
    for key, (lo, hi) in LIMITS.items():
        if key in raw:
            try:
                x = float(raw[key])
            except (TypeError, ValueError):
                continue
            if math.isfinite(x):
                values[key] = clamp(x, lo, hi)
    return values


@dataclass(frozen=True)
class Environment:
    temp: float
    h: float
    radiation: bool = False


@dataclass
class StringState:
    idx: int
    note: str
    f0: float
    dia_m: float
    area_core: float
    mu0: float
    mass: float
    F0: float
    EA: float
    nat0: float
    cap: float
    surf_area: float
    temp: float
    peg_strain: float = 0.0
    travel: float = 0.0
    freq: float = 0.0
    cents: float = 0.0
    tension: float = 0.0
    length: float = 0.0
    neck_strain: float = 0.0
    string_strain: float = 0.0
    spring_travel: float = 0.0
    tau_s: float = math.inf
    peak: float = 0.0
    entropy: float = 0.0


@dataclass
class Rig:
    gear: dict[str, Any]
    design: dict[str, Any]
    initial: float
    L0: float
    strings: list[StringState]
    neck_temp: float
    time: float = 0.0
    peak: float = 0.0
    peak_at: float = 0.0
    heat: float = 0.0
    entropy: float = 0.0
    neck_entropy: float = 0.0
    bridge_float: float = 0.0
    whammy: float = 0.0


def create_rig(
    gear: dict[str, Any] | None = None,
    design: dict[str, Any] | None = None,
    initial: float = 20.0,
    detune: bool = False,
) -> Rig:
    resolved_gear = resolve_gear(gear)
    resolved_design = normalize_design(design)
    L0 = resolved_gear["body"]["scale_in"] * 0.0254
    str_mat = resolved_gear["str_mat"]
    mils = resolved_gear["gauge"]["mils"]

    strings: list[StringState] = []
    for idx, f0 in enumerate(STRING_FREQS):
        dia_m = mils[idx] * 0.0000254
        core_dia = dia_m / 2.0 if idx >= 3 else dia_m
        area_core = math.pi * (core_dia / 2.0) ** 2
        wrap = 0.72 * (math.pi * (dia_m / 2.0) ** 2 - area_core) if idx >= 3 else 0.0
        mu0 = str_mat["rho"] * (area_core + wrap)
        mass = mu0 * L0
        F0 = mu0 * (2.0 * L0 * f0) ** 2
        EA = str_mat["E"] * area_core
        nat0 = L0 / (1.0 + F0 / EA)
        peg_strain = 0.0
        if detune:
            peg_strain = (1.0 + F0 / EA) / (1.0 + F0 * (2.0 ** (DETUNE_OFFSET_CENTS[idx] / 600.0)) / EA) - 1.0
        strings.append(
            StringState(
                idx=idx,
                note=STRING_NOTES[idx],
                f0=f0,
                dia_m=dia_m,
                area_core=area_core,
                mu0=mu0,
                mass=mass,
                F0=F0,
                EA=EA,
                nat0=nat0,
                cap=mass * str_mat["cp"],
                surf_area=math.pi * dia_m * L0,
                temp=float(initial),
                peg_strain=peg_strain,
                freq=f0,
                tension=F0,
            )
        )

    rig = Rig(
        gear=resolved_gear,
        design=resolved_design,
        initial=float(initial),
        L0=L0,
        strings=strings,
        neck_temp=float(initial),
    )
    evaluate_rig(rig, 0.0)
    return rig


def is_floating_bridge(rig: Rig) -> bool:
    # checks if bridge floats
    return bool(rig.gear["bridge"]["floating"] and not rig.gear.get("tremol_no", False))


def node_conductance(temp: float, env: Environment, area: float, neck_tau: float = 0.0) -> tuple[float, float]:
    # gets convection and radiation
    conv = env.h * area
    if neck_tau > 0.0:
        conv /= 1.0 + conv * neck_tau / THERMO["neck_capacity"]
    if env.radiation:
        a = env.temp + 273.15
        b = temp + 273.15
        rad = THERMO["emissivity"] * THERMO["sigma"] * area * (a + b) * (a * a + b * b)
    else:
        rad = 0.0
    return conv, rad


def thermal_node(temp: float, env: Environment, area: float, capacity: float, dt: float, neck_tau: float = 0.0) -> tuple[float, float, float, float, float]:
    # updates node temp and entropy
    conv, rad = node_conductance(temp, env, area, neck_tau)
    nxt = temp + (env.temp - temp) * (-math.expm1(-(conv + rad) * dt / capacity))
    change = nxt - temp
    heat = capacity * change
    entropy = max(0.0, capacity * (math.log1p(change / (temp + 273.15)) - change / (env.temp + 273.15)))
    return nxt, heat, entropy, conv, rad


def thermal_geometry(rig: Rig, s: StringState, bridge_float_override: float | None = None) -> dict[str, float]:
    # computes thermal expansion geometry
    d = rig.design
    g = rig.gear
    mode = d["mode"]
    neck = g["neck"]["alpha"] * 1e-6 * (rig.neck_temp - THERMO["reference"])
    string = g["str_mat"]["alpha"] * 1e-6 * (s.temp - THERMO["reference"])
    saddle_lift = math.hypot(rig.L0, g.get("saddle_height_mm", 2.0) / 1000.0) - rig.L0
    nut = g["nut"]
    tuner = g["tuners"]
    if nut["has_lock"] and g.get("nut_locked", True):
        slip_coeff = 0.0
    else:
        slip_coeff = nut["slip_coeff"] * tuner["wrap_slip"]
    behind_leak = slip_coeff * nut["behind_ratio"] * string
    bfloat = rig.bridge_float if bridge_float_override is None else bridge_float_override
    L = rig.L0 * (1.0 + neck) + saddle_lift + bfloat
    nat = s.nat0 * (1.0 + string + behind_leak) * (1.0 + s.peg_strain)
    if mode == "spring":
        k = 1000.0 * d["spring"]
    elif mode == "compliance":
        k = 1000.0 * d["spring"] / (d["ratio"] ** 2)
    else:
        k = math.inf
    bridge_factor = 0.80 if (g["bridge"]["id"] == "floyd" and g.get("tremol_no", False)) else g["bridge"]["stability"]
    return {
        "neck": neck,
        "string": string,
        "behind_leak": behind_leak,
        "L": L,
        "nat": nat,
        "k": k,
        "EA": s.EA * bridge_factor,
        "slip_coeff": slip_coeff,
    }


def _force_for_pitch(s: StringState, support: float, stiffness: float, freq: float) -> float:
    # solves force for target pitch
    factor = 4.0 * s.mass * (freq ** 2)
    if math.isinf(stiffness):
        return factor * support
    return factor * (support + s.F0 / stiffness) / (1.0 + factor / stiffness)


def solve_tension(s: StringState, geom: dict[str, float], travel: float, active: bool) -> dict[str, float]:
    # solves string tension and cents
    natural = geom["nat"] + (travel if active else 0.0)
    support = geom["L"] + (0.0 if active else travel)
    nominal_strain = s.F0 / s.EA
    denom = 1.0 if math.isinf(geom["k"]) else 1.0 + geom["EA"] / (natural * geom["k"])
    change = geom["EA"] * (support / natural - 1.0 - nominal_strain) / denom
    low = _force_for_pitch(s, support, geom["k"], s.f0 * MIN_PITCH_RATIO)
    high = _force_for_pitch(s, support, geom["k"], s.f0 * MAX_PITCH_RATIO)
    raw_force = s.F0 + change
    eps = 1e-8
    if raw_force <= low + eps:
        force = low
        cents = -MAX_PITCH_CENTS
    elif raw_force >= high - eps:
        force = high
        cents = MAX_PITCH_CENTS
    else:
        force = raw_force
        length = support if math.isinf(geom["k"]) else support - (force - s.F0) / geom["k"]
        cents = clamp(
            1200.0 * math.log2(0.5 * math.sqrt(force / (s.mass * length)) / s.f0),
            -MAX_PITCH_CENTS,
            MAX_PITCH_CENTS,
        )
    length = support if math.isinf(geom["k"]) else support - (force - s.F0) / geom["k"]
    return {"force": force, "length": length, "freq": s.f0 * (2.0 ** (cents / 1200.0)), "cents": cents}


def floating_bridge_position(rig: Rig) -> float:
    if not is_floating_bridge(rig):
        return 0.0
    k_cavity = rig.gear.get("cavity_spring_k", 42.0) * 1000.0
    active = rig.design["mode"] == "feedback"
    force_change = 0.0
    string_stiffness = 0.0
    for s in rig.strings:
        geom = thermal_geometry(rig, s, bridge_float_override=0.0)
        pt = solve_tension(s, geom, s.travel, active)
        force_change += pt["force"] - s.F0
        string_stiffness += geom["EA"] / geom["nat"]
    return clamp(-force_change / (k_cavity + string_stiffness) - rig.whammy * 0.002, -0.0045, 0.0045)


def evaluate_rig(rig: Rig, dt: float) -> None:
    d = rig.design
    mode = d["mode"]
    active = mode == "feedback"
    limit = d["limit"] / 1000.0
    rig.bridge_float = floating_bridge_position(rig)
    for s in rig.strings:
        geom = thermal_geometry(rig, s)
        target = 0.0
        if mode == "bimetal":
            target = rig.L0 * d["alpha"] * 1e-6 * (rig.neck_temp - 20.0) * d["gain"] / 100.0
        elif mode == "thermal":
            target = rig.L0 * d["alpha"] * 1e-6 * (s.temp - 20.0) * d["gain"] / 100.0
        elif mode == "dual":
            target = rig.L0 * (geom["string"] - geom["neck"]) * d["gain"] / 100.0
        elif active:
            measured = solve_tension(s, geom, s.travel, True)["freq"]
            sensitivity = geom["EA"] * (1.0 + s.F0 / s.EA) / (2.0 * s.F0 * s.nat0)
            target = s.travel + math.log(measured / s.f0) / sensitivity
        target = clamp(target, -limit, limit)
        if dt > 0.0:
            rate_scale = (d["gain"] / 100.0) if active else 1.0
            response = -math.expm1(-dt * rate_scale / d["lag"])
            movement = (target - s.travel) * response
            if active:
                cap = dt * d["rate"] / 1000.0
                s.travel += clamp(movement, -cap, cap)
            else:
                s.travel += movement
        pt = solve_tension(s, geom, s.travel, active)
        s.tension = pt["force"]
        s.freq = pt["freq"]
        s.cents = pt["cents"]
        s.length = pt["length"]
        s.neck_strain = geom["neck"]
        s.string_strain = geom["string"]
        s.spring_travel = 0.0 if math.isinf(geom["k"]) else (s.F0 - s.tension) / geom["k"]
        s.peak = max(s.peak, abs(s.cents))
        if s.peak > rig.peak:
            rig.peak = s.peak
            rig.peak_at = rig.time


def advance_rig(rig: Rig, env: Environment, dt: float, max_step: float = THERMO["max_step"]) -> None:
    # steps thermal ODE forward
    if dt <= 0.0:
        return
    n = max(1, math.ceil(dt / max_step))
    step = dt / n
    for _ in range(n):
        nxt_n, q_n, s_n, _, _ = thermal_node(
            rig.neck_temp, env, THERMO["neck_area"], THERMO["neck_capacity"], step, rig.gear["neck"]["tau"]
        )
        rig.neck_temp = nxt_n
        rig.heat += q_n
        rig.entropy += s_n
        rig.neck_entropy += s_n
        for s in rig.strings:
            nxt_s, q_s, ent_s, conv, rad = thermal_node(s.temp, env, s.surf_area, s.cap, step)
            s.temp = nxt_s
            s.entropy += ent_s
            s.tau_s = (s.cap / (conv + rad)) if (conv + rad) > 0.0 else math.inf
            rig.heat += q_s
            rig.entropy += ent_s
        rig.time += step
        evaluate_rig(rig, step)


def nut_blocks_pegs(gear: dict[str, Any]) -> bool:
    # checks locked nut state
    return bool(gear["nut"]["has_lock"] and gear.get("nut_locked", True) and not gear["bridge"]["has_fine_tuners"])


def retune_rig(rig: Rig, string_index: int, delta_cents: float) -> bool:
    # retunes string within limits
    s = rig.strings[string_index]
    if not math.isfinite(delta_cents) or nut_blocks_pegs(rig.gear):
        return False
    target = clamp(s.cents + delta_cents, -MAX_PITCH_CENTS, MAX_PITCH_CENTS)
    if target == s.cents:
        return False
    previous = s.peg_strain
    geom = thermal_geometry(rig, s)
    active = rig.design["mode"] == "feedback"
    support = geom["L"] + (0.0 if active else s.travel)
    force = _force_for_pitch(s, support, geom["k"], s.f0 * (2.0 ** (target / 1200.0)))
    length = support if math.isinf(geom["k"]) else support - (force - s.F0) / geom["k"]
    natural = length / (1.0 + s.F0 / s.EA + (force - s.F0) / geom["EA"]) - (s.travel if active else 0.0)
    inverse = natural / (s.nat0 * (1.0 + geom["string"] + geom["behind_leak"])) - 1.0
    if not math.isfinite(inverse):
        return False
    strain_limit = 0.025
    s.peg_strain = clamp(inverse, -strain_limit, strain_limit)

    if is_floating_bridge(rig):
        def pitch_at_bridge() -> float:
            bf = floating_bridge_position(rig)
            return solve_tension(s, thermal_geometry(rig, s, bridge_float_override=bf), s.travel, active)["cents"]

        endpoint = abs(target) >= MAX_PITCH_CENTS
        tol = 0.0 if endpoint else 0.012
        closest = s.peg_strain
        err = abs(pitch_at_bridge() - target)
        lo, hi = -strain_limit, strain_limit
        if err > tol:
            for _ in range(24):
                cand = 0.5 * (lo + hi)
                s.peg_strain = cand
                c = pitch_at_bridge()
                diff = abs(c - target)
                if diff < err or (endpoint and diff == 0.0):
                    closest = cand
                    err = diff
                if not endpoint and err <= tol:
                    break
                if c > target or (c == target and target == MAX_PITCH_CENTS):
                    lo = cand
                else:
                    hi = cand
        s.peg_strain = closest

    if s.peg_strain == previous:
        return False
    evaluate_rig(rig, 0.0)
    return True


def drift_now(rig: Rig) -> float:
    return max(abs(s.cents) for s in rig.strings)


def thermal_balance(rig: Rig) -> float:
    return THERMO["neck_capacity"] * (rig.neck_temp - rig.initial) + sum(
        s.cap * (s.temp - rig.initial) for s in rig.strings
    )


def rig_snapshot(rig: Rig, env: Environment | None = None) -> dict[str, Any]:
    return {
        "time": round(rig.time, 3),
        "room": env.temp if env else None,
        "h": env.h if env else None,
        "radiation": env.radiation if env else None,
        "neck": round(rig.neck_temp, 4),
        "strings_temp": [round(s.temp, 4) for s in rig.strings],
        "strings_cents": [round(s.cents, 4) for s in rig.strings],
        "strings_freq": [round(s.freq, 4) for s in rig.strings],
        "strings_tension": [round(s.tension, 4) for s in rig.strings],
        "notes": [s.note for s in rig.strings],
        "drift": round(drift_now(rig), 4),
        "peak": round(rig.peak, 4),
        "heat": round(rig.heat, 4),
        "energy_residual": round(rig.heat - thermal_balance(rig), 9),
        "entropy": round(rig.entropy, 6),
        "neck_entropy": round(rig.neck_entropy, 6),
    }


def run_protocol(
    gear: dict[str, Any] | None,
    design: dict[str, Any] | None,
    protocol: dict[str, Any],
    step: float = THERMO["max_step"],
    trace: bool = True,
    record_interval: float = 5.0,
) -> dict[str, Any]:
    start_temp = float(protocol.get("start", 20.0))
    rig = create_rig(gear, design, initial=start_temp)
    data: list[dict[str, Any]] = []
    next_record = record_interval
    previous = 0.0
    if trace:
        data.append(rig_snapshot(rig, Environment(start_temp, 0.0, False)))
    for phase in protocol["phases"]:
        env = Environment(float(phase["t"]), float(phase["h"]), bool(phase.get("r", False)))
        end = previous + float(phase["sec"])
        while rig.time < end - 1e-8:
            advance_rig(rig, env, min(step, end - rig.time), step)
            if trace and (rig.time >= next_record or rig.time >= end - 1e-8):
                data.append(rig_snapshot(rig, env))
                next_record = rig.time + record_interval
        previous = end
    last_t = float(protocol["phases"][-1]["t"])
    return {
        "duration": rig.time,
        "peak": rig.peak,
        "final": drift_now(rig),
        "neck": rig.neck_temp,
        "strings": [s.temp for s in rig.strings],
        "peaks": [s.peak for s in rig.strings],
        "finals": [s.cents for s in rig.strings],
        "entropy": rig.entropy,
        "neck_entropy": rig.neck_entropy,
        "heat": rig.heat,
        "energy_residual": rig.heat - thermal_balance(rig),
        "equilibrated": abs(rig.neck_temp - last_t) <= 0.5 and all(abs(s.temp - last_t) <= 0.5 for s in rig.strings),
        "data": data,
    }
