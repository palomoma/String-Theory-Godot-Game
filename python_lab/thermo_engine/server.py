"""Lightweight local HTTP/JSON server bridging the Python thermo engine to Godot 4.

Uses only the Python standard library so no extra web framework is required.
Binds strictly to 127.0.0.1.
"""

from __future__ import annotations

import argparse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import threading
from typing import Any

from .campaign import GuitarExperiment
from .materials import PROTOCOLS, catalog_payload
from .model import (
    Environment,
    Rig,
    THERMO,
    advance_rig,
    create_rig,
    retune_rig,
    rig_snapshot,
    run_protocol,
)


class ChamberState:
    def __init__(self) -> None:
        self.lock = threading.Lock()
        self.rig: Rig = create_rig()
        self.env: Environment = Environment(20.0, 12.0, False)
        self.m2_rig: Rig = create_rig(initial=20.0, detune=True)
        self.campaign: GuitarExperiment | None = None

    def lab_action(self, payload: dict[str, Any]) -> dict[str, Any]:
        with self.lock:
            if payload.get("action") == "mount":
                self.campaign = GuitarExperiment(int(payload["mission"]), payload.get("gear", {}))
            elif self.campaign is None or payload.get("session") != self.campaign.token:
                raise ValueError("This lab session ended. Remount the guitar to restart the trial.")
            else:
                self.campaign.act(payload)
            return self.campaign.output()

    def m2_snapshot(self, safeguard_note: str = "") -> dict[str, Any]:
        tol = 3.0
        rows = []
        for s in self.m2_rig.strings:
            rows.append({
                "idx": s.idx,
                "note": s.note,
                "f0": round(s.f0, 4),
                "freq": round(s.freq, 4),
                "cents": round(s.cents, 3),
                "tension": round(s.tension, 3),
                "mu0": round(s.mu0, 8),
                "L0": round(self.m2_rig.L0, 5),
                "in_tune": abs(s.cents) <= tol,
                "at_limit": abs(s.cents) >= 499.9,
            })
        return {
            "strings": rows,
            "tolerance_cents": tol,
            "all_in_tune": all(r["in_tune"] for r in rows),
            "floating_bridge": bool(self.m2_rig.gear["bridge"]["floating"]),
            "safeguard_note": safeguard_note,
        }

    def m2_start(self, payload: dict[str, Any]) -> dict[str, Any]:
        with self.lock:
            self.m2_rig = create_rig(payload.get("gear"), None, initial=20.0, detune=True)
            return self.m2_snapshot()

    def m2_retune(self, payload: dict[str, Any]) -> dict[str, Any]:
        with self.lock:
            idx = max(0, min(5, int(payload.get("string_index", 0))))
            delta = float(payload.get("delta_cents", 0.0))
            before = self.m2_rig.strings[idx].cents
            changed = retune_rig(self.m2_rig, idx, delta)
            after = self.m2_rig.strings[idx].cents
            note = ""
            if abs(after) >= 499.9:
                note = "Gameplay safeguard: reached +-500 cent tuning limit (prevents string slack or over-tension)."
            elif not changed and abs(before) >= 499.9:
                note = "Gameplay safeguard: peg clamped at +-500 cents."
            return self.m2_snapshot(note)

    def reset(self, payload: dict[str, Any]) -> dict[str, Any]:
        with self.lock:
            initial = float(payload.get("initial_temp", 20.0))
            detune = bool(payload.get("detune", False))
            self.rig = create_rig(payload.get("gear"), payload.get("design"), initial=initial, detune=detune)
            self.env = Environment(
                float(payload.get("env_temp", initial)),
                float(payload.get("h", 12.0)),
                bool(payload.get("radiation", False)),
            )
            return rig_snapshot(self.rig, self.env)

    def step(self, payload: dict[str, Any]) -> dict[str, Any]:
        with self.lock:
            if "env_temp" in payload or "h" in payload or "radiation" in payload:
                self.env = Environment(
                    float(payload.get("env_temp", self.env.temp)),
                    float(payload.get("h", self.env.h)),
                    bool(payload.get("radiation", self.env.radiation)),
                )
            dt = float(payload.get("dt", 1.0))
            max_step = float(payload.get("max_step", THERMO["max_step"]))
            advance_rig(self.rig, self.env, max(0.0, min(dt, 60.0)), max_step=max(0.05, max_step))
            return rig_snapshot(self.rig, self.env)

    def retune(self, payload: dict[str, Any]) -> dict[str, Any]:
        with self.lock:
            idx = int(payload.get("string_index", 0))
            delta = float(payload.get("delta_cents", 0.0))
            changed = retune_rig(self.rig, idx, delta)
            snap = rig_snapshot(self.rig, self.env)
            snap["changed"] = changed
            return snap

    def status(self) -> dict[str, Any]:
        with self.lock:
            return rig_snapshot(self.rig, self.env)


STATE = ChamberState()


def _resolve_protocol(payload: dict[str, Any]) -> dict[str, Any]:
    proto = payload.get("protocol", "hot")
    if isinstance(proto, str):
        if proto not in PROTOCOLS:
            raise ValueError(f"Unknown protocol '{proto}'. Valid: {list(PROTOCOLS)}")
        return PROTOCOLS[proto]
    if isinstance(proto, dict) and "phases" in proto:
        return proto
    raise ValueError("Invalid protocol specification.")


def _summarize(result: dict[str, Any]) -> dict[str, Any]:
    return {
        "duration": round(result["duration"], 3),
        "peak_cents": round(result["peak"], 4),
        "final_cents": round(result["final"], 4),
        "neck_temp": round(result["neck"], 4),
        "strings_temp": [round(x, 4) for x in result["strings"]],
        "strings_peak_cents": [round(x, 4) for x in result["peaks"]],
        "strings_final_cents": [round(x, 4) for x in result["finals"]],
        "heat_j": round(result["heat"], 4),
        "energy_residual_j": round(result["energy_residual"], 9),
        "entropy_j_per_k": round(result["entropy"], 6),
        "equilibrated": result["equilibrated"],
    }


class ThermoHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    state = STATE

    def log_message(self, format: str, *args: Any) -> None:  # noqa: A002
        return

    def _send_json(self, code: int, body: dict[str, Any]) -> None:
        raw = json.dumps(body).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def _read_json(self) -> dict[str, Any]:
        length = int(self.headers.get("Content-Length", "0"))
        if length <= 0:
            return {}
        return json.loads(self.rfile.read(length).decode("utf-8"))

    def do_GET(self) -> None:  # noqa: N802
        if self.path == "/health":
            self._send_json(200, {"ok": True, "engine": "thermo_v18_py_m2", "guitar_campaign": True, "state": self.state.status()})
        elif self.path == "/catalog":
            self._send_json(200, catalog_payload())
        else:
            self._send_json(404, {"error": f"Unknown endpoint {self.path}"})

    def do_POST(self) -> None:  # noqa: N802
        try:
            payload = self._read_json()
            if self.path == "/reset":
                self._send_json(200, self.state.reset(payload))
            elif self.path == "/step":
                self._send_json(200, self.state.step(payload))
            elif self.path == "/retune":
                self._send_json(200, self.state.retune(payload))
            elif self.path == "/campaign/guitar":
                self._send_json(200, self.state.lab_action(payload))
            elif self.path == "/mission2/start":
                self._send_json(200, self.state.m2_start(payload))
            elif self.path == "/mission2/retune":
                self._send_json(200, self.state.m2_retune(payload))
            elif self.path == "/simulate":
                protocol = _resolve_protocol(payload)
                dt = float(payload.get("dt", THERMO["max_step"]))
                record_interval = float(payload.get("record_interval", 10.0))
                res = run_protocol(
                    payload.get("gear"),
                    payload.get("design"),
                    protocol,
                    step=max(0.05, dt),
                    trace=True,
                    record_interval=max(1.0, record_interval),
                )
                self._send_json(200, {"summary": _summarize(res), "trace": res["data"]})
            elif self.path == "/compare":
                protocol = _resolve_protocol(payload)
                dt = float(payload.get("dt", THERMO["max_step"]))
                res_a = run_protocol(payload.get("gear_a"), payload.get("design_a"), protocol, step=max(0.05, dt), trace=False)
                res_b = run_protocol(payload.get("gear_b"), payload.get("design_b"), protocol, step=max(0.05, dt), trace=False)
                sa, sb = _summarize(res_a), _summarize(res_b)
                self._send_json(
                    200,
                    {
                        "a": sa,
                        "b": sb,
                        "delta_peak_cents": round(sb["peak_cents"] - sa["peak_cents"], 4),
                        "delta_final_cents": round(sb["final_cents"] - sa["final_cents"], 4),
                        "delta_entropy_j_per_k": round(sb["entropy_j_per_k"] - sa["entropy_j_per_k"], 6),
                    },
                )
            else:
                self._send_json(404, {"error": f"Unknown endpoint {self.path}"})
        except Exception as exc:  # noqa: BLE001
            self._send_json(400, {"error": str(exc)})


def main() -> None:
    parser = argparse.ArgumentParser(description="String Theory Thermal Frontiers HTTP/JSON server")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    server = ThreadingHTTPServer((args.host, args.port), ThermoHandler)
    print(f"Thermo Engine server listening on http://{args.host}:{args.port} (Ctrl+C to stop)")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
