"""Material, hardware, protocol, and mission catalogs ported from V18 HTML kernel."""

from __future__ import annotations

STRING_NOTES: tuple[str, ...] = ("E4", "B3", "G3", "D3", "A2", "E2")
STRING_FREQS: tuple[float, ...] = (329.6276, 246.9417, 195.9977, 146.8324, 110.0, 82.4069)

BODIES: dict[str, dict] = {
    "lp": {"id": "lp", "name": "Les Paul Prophecy", "scale_in": 24.75, "style": "lp"},
    "acoustic": {"id": "acoustic", "name": "Dreadnought Acoustic", "scale_in": 0.645 / 0.0254, "style": "acoustic"},
    "strat": {"id": "strat", "name": "Stratocaster", "scale_in": 25.5, "style": "strat"},
    "tele": {"id": "tele", "name": "Telecaster", "scale_in": 25.5, "style": "tele"},
    "ec1000": {"id": "ec1000", "name": "ESP LTD EC-1000", "scale_in": 24.75, "style": "ec1000"},
    "superstrat": {"id": "superstrat", "name": "Modern Superstrat", "scale_in": 25.5, "style": "superstrat"},
    "flyingv": {"id": "flyingv", "name": "Gibson Flying V", "scale_in": 24.75, "style": "flyingv"},
}

NECKS: dict[str, dict] = {
    "mahogany": {"id": "mahogany", "name": "Mahogany Neck", "alpha": 5.0, "tau": 720.0, "cost": 0},
    "maple": {"id": "maple", "name": "Hard Rock Maple Neck", "alpha": 4.2, "tau": 680.0, "cost": 0},
    "roasted": {"id": "roasted", "name": "Roasted Maple Neck", "alpha": 3.1, "tau": 640.0, "cost": 160},
    "carbon": {"id": "carbon", "name": "Carbon Fiber Composite Neck", "alpha": 1.4, "tau": 420.0, "cost": 320},
}

BRIDGES: dict[str, dict] = {
    "tom": {"id": "tom", "name": "Fixed Tune-O-Matic + Stopbar", "stability": 1.0, "floating": False, "has_locking_nut": False, "has_fine_tuners": False, "cost": 0},
    "hardtail": {"id": "hardtail", "name": "Fixed String-Through Hardtail", "stability": 0.94, "floating": False, "has_locking_nut": False, "has_fine_tuners": False, "cost": 120},
    "trem": {"id": "trem", "name": "Floating 2-Point Tremolo", "stability": 1.15, "floating": True, "has_locking_nut": False, "has_fine_tuners": False, "cost": 0},
    "floyd": {"id": "floyd", "name": "Floating Floyd Rose + Fine Tuners", "stability": 0.85, "floating": True, "has_locking_nut": True, "has_fine_tuners": True, "cost": 240},
}

NUTS: dict[str, dict] = {
    "open_nut": {"id": "open_nut", "name": "Open Slotted Nut", "slip_coeff": 1.0, "behind_ratio": 0.14, "has_lock": False, "cost": 0},
    "roller_nut": {"id": "roller_nut", "name": "LSR Low-Friction Roller Nut", "slip_coeff": 0.25, "behind_ratio": 0.08, "has_lock": False, "cost": 110},
    "locking_nut": {"id": "locking_nut", "name": "Floyd-Style Locking Nut", "slip_coeff": 0.0, "behind_ratio": 0.0, "has_lock": True, "cost": 190},
}

TUNERS: dict[str, dict] = {
    "standard_tuners": {"id": "standard_tuners", "name": "Standard 14:1 Die-Cast", "wrap_slip": 1.0, "ratio": 14, "locking": False, "cost": 0},
    "locking_tuners": {"id": "locking_tuners", "name": "Precision 18:1 Locking", "wrap_slip": 0.10, "ratio": 18, "locking": True, "cost": 140},
}

STRINGS: dict[str, dict] = {
    "nickel_steel": {"id": "nickel_steel", "name": "Nickel-Plated Steel", "alpha": 11.5, "E": 205e9, "rho": 7850.0, "cp": 470.0, "cost": 0},
    "stainless": {"id": "stainless", "name": "Stainless Steel", "alpha": 14.5, "E": 193e9, "rho": 8000.0, "cp": 500.0, "cost": 0},
    "titanium": {"id": "titanium", "name": "Titanium-Core Alloy", "alpha": 8.6, "E": 114e9, "rho": 4430.0, "cp": 526.0, "cost": 180},
    "invar": {"id": "invar", "name": "Invar-36 Composite Core", "alpha": 2.0, "E": 145e9, "rho": 8050.0, "cp": 515.0, "cost": 340},
}

GAUGES: dict[str, dict] = {
    "9-42": {"id": "9-42", "name": "Super Light (.009 - .042)", "mils": [9, 11, 16, 24, 32, 42]},
    "10-46": {"id": "10-46", "name": "Regular Light (.010 - .046)", "mils": [10, 13, 17, 26, 36, 46]},
    "11-52": {"id": "11-52", "name": "Heavy Bottom (.011 - .052)", "mils": [11, 14, 18, 30, 42, 52]},
}

PROTOCOLS: dict[str, dict] = {
    "cold": {
        "name": "Cryogenic recovery",
        "start": 20.0,
        "phases": [{"t": -10.0, "h": 18.0, "r": False, "sec": 600.0}, {"t": 20.0, "h": 12.0, "r": False, "sec": 900.0}],
    },
    "hot": {
        "name": "Desert heat",
        "start": 20.0,
        "phases": [{"t": 45.0, "h": 45.0, "r": False, "sec": 900.0}],
    },
    "shock": {
        "name": "Rapid transitions",
        "start": 20.0,
        "phases": [
            {"t": -5.0, "h": 35.0, "r": False, "sec": 180.0},
            {"t": 35.0, "h": 60.0, "r": False, "sec": 360.0},
            {"t": 20.0, "h": 12.0, "r": False, "sec": 480.0},
        ],
    },
    "stage": {
        "name": "Concert heating",
        "start": 20.0,
        "phases": [{"t": 42.0, "h": 50.0, "r": True, "sec": 300.0}, {"t": 22.0, "h": 12.0, "r": False, "sec": 600.0}],
    },
    "vacuum": {
        "name": "Orbital eclipse",
        "start": 20.0,
        "phases": [{"t": 60.0, "h": 0.0, "r": True, "sec": 900.0}, {"t": -25.0, "h": 0.0, "r": True, "sec": 900.0}],
    },
}

MISSIONS: list[dict] = [
    {"id": 1, "key": "orientation", "title": "M1: Orientation & Standard Tuning", "npc": "Dr. Anita Penkova", "init_temp": 20, "amb_temp": 20, "conv_h": 12, "tol_cents": 3.0},
    {"id": 2, "key": "cryo", "title": "M2: Frozen Guitar Recovery (-10°C)", "npc": "Katrina", "init_temp": -10, "amb_temp": 20, "conv_h": 12, "tol_cents": 4.0},
    {"id": 3, "key": "desert", "title": "M3: Heat Chamber Energy Audit", "npc": "Stephanie", "init_temp": 20, "amb_temp": 50, "conv_h": 45, "tol_cents": 4.0},
    {"id": 4, "key": "transient", "title": "M4: Rapid Thermal Transient", "npc": "Dr. Anita Penkova", "init_temp": -5, "amb_temp": 35, "conv_h": 60, "tol_cents": 4.0},
    {"id": 5, "key": "concert", "title": "M5: Live Concert Emergency", "npc": "Andrew", "init_temp": 20, "amb_temp": 42, "conv_h": 50, "radiation": True, "tol_cents": 4.0, "countdown_sec": 75},
    {"id": 6, "key": "orbital", "title": "M6: Radiation in a Vacuum", "npc": "Stephanie", "init_temp": -15, "amb_temp": 60, "conv_h": 0, "radiation": True, "tol_cents": 4.0},
    {"id": 7, "key": "alloy", "title": "M7: String Alloy A/B Test", "npc": "Andrew", "init_temp": 20, "amb_temp": 45, "conv_h": 40, "tol_cents": 3.0},
    {"id": 8, "key": "capstone", "title": "M8: Passive Thermal Stability Capstone", "npc": "Dr. Anita Penkova", "init_temp": 20, "amb_temp": 45, "conv_h": 45, "tol_cents": 8.0},
    {"id": 9, "key": "synthesis", "title": "M9: Full Orbital Synthesis", "npc": "Dr. Anita Penkova", "init_temp": 20, "amb_temp": -15, "conv_h": 0, "radiation": True, "tol_cents": 10.0},
]


def default_gear() -> dict:
    # returns default guitar parts
    return {
        "body": dict(BODIES["lp"]),
        "neck": dict(NECKS["mahogany"]),
        "bridge": dict(BRIDGES["tom"]),
        "nut": dict(NUTS["open_nut"]),
        "tuners": dict(TUNERS["standard_tuners"]),
        "str_mat": dict(STRINGS["nickel_steel"]),
        "gauge": dict(GAUGES["10-46"]),
        "saddle_height_mm": 2.0,
        "cavity_spring_k": 42.0,
        "nut_locked": True,
        "tremol_no": False,
    }


def resolve_gear(spec: dict | None = None) -> dict:
    """Build a full gear dictionary from ID strings or partial dicts."""
    # maps IDs to full gear
    gear = default_gear()
    if not spec:
        return gear
    mapping = [
        ("body", BODIES),
        ("neck", NECKS),
        ("bridge", BRIDGES),
        ("nut", NUTS),
        ("tuners", TUNERS),
        ("str_mat", STRINGS),
        ("gauge", GAUGES),
    ]
    for key, table in mapping:
        val = spec.get(key)
        if isinstance(val, str) and val in table:
            gear[key] = dict(table[val])
        elif isinstance(val, dict) and val.get("id") in table:
            gear[key] = dict(table[val["id"]])
    for scalar in ("saddle_height_mm", "cavity_spring_k"):
        if scalar in spec:
            gear[scalar] = float(spec[scalar])
    for flag in ("nut_locked", "tremol_no"):
        if flag in spec:
            gear[flag] = bool(spec[flag])
    return gear


def catalog_payload() -> dict:
    # returns UI catalog options
    return {
        "bodies": list(BODIES.values()),
        "necks": list(NECKS.values()),
        "bridges": list(BRIDGES.values()),
        "nuts": list(NUTS.values()),
        "tuners": list(TUNERS.values()),
        "strings": list(STRINGS.values()),
        "gauges": list(GAUGES.values()),
        "protocols": PROTOCOLS,
        "missions": MISSIONS,
    }
