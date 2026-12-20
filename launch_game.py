"""Single-click launcher for String Theory: Thermal Frontiers.

Starts the local Python thermodynamic server if not already running,
waits for /health readiness, launches Godot 4, and cleanly shuts down
the server on exit (if this launcher started it).
"""

from __future__ import annotations

import json
from pathlib import Path
import subprocess
import sys
import time
import urllib.error
import urllib.request

ROOT = Path(__file__).resolve().parent
VENV_PYTHON = ROOT / ".venv" / "Scripts" / "python.exe"
PYTHON_LAB_DIR = ROOT / "python_lab"
GODOT_PROJECT_DIR = ROOT / "godot_project"
GODOT_EXE_CANDIDATES = [
    Path(r"C:\Users\andre\New folder\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"),
    Path(r"C:\Users\andre\New folder\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"),
]
HEALTH_URL = "http://127.0.0.1:8765/health"


def is_server_ready() -> tuple[bool, str]:
    try:
        with urllib.request.urlopen(HEALTH_URL, timeout=1.0) as resp:
            if resp.status != 200:
                return False, ""
            data = json.loads(resp.read().decode("utf-8"))
            return bool(data.get("ok")), str(data.get("engine", ""))
    except (urllib.error.URLError, TimeoutError, ValueError, OSError):
        return False, ""


def find_godot() -> Path | None:
    for candidate in GODOT_EXE_CANDIDATES:
        if candidate.is_file():
            return candidate
    return None


def main() -> int:
    if not VENV_PYTHON.is_file():
        print(f"[ERROR] Python virtual environment not found at:\n  {VENV_PYTHON}")
        print("Create it with: python -m venv .venv && .venv\\Scripts\\python.exe -m pip install -r python_lab\\requirements.txt")
        return 1

    godot_exe = find_godot()
    if godot_exe is None:
        print("[ERROR] Godot 4 executable not found at expected path:")
        for c in GODOT_EXE_CANDIDATES:
            print(f"  - {c}")
        return 1

    server_proc: subprocess.Popen[bytes] | None = None
    started_server = False

    ready, engine_tag = is_server_ready()
    if ready:
        if engine_tag != "thermo_v18_py_m2":
            print(f"[WARNING] Existing server on 127.0.0.1:8765 has older engine '{engine_tag}'. Restart it if Mission 2 endpoints fail.")
        else:
            print("[Launcher] Python thermo server already running on http://127.0.0.1:8765.")
    else:
        print("[Launcher] Starting Python thermo server...")
        creationflags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        server_proc = subprocess.Popen(
            [str(VENV_PYTHON), "-m", "thermo_engine.server", "--host", "127.0.0.1", "--port", "8765"],
            cwd=str(PYTHON_LAB_DIR),
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
            creationflags=creationflags,
        )
        started_server = True

        deadline = time.monotonic() + 12.0
        while time.monotonic() < deadline:
            if server_proc.poll() is not None:
                err = server_proc.stderr.read().decode("utf-8", errors="replace") if server_proc.stderr else ""
                print(f"[ERROR] Python thermo server exited unexpectedly (code {server_proc.returncode}).\n{err}")
                return 1
            ok, _ = is_server_ready()
            if ok:
                break
            time.sleep(0.25)
        else:
            print("[ERROR] Timed out waiting for Python thermo server at http://127.0.0.1:8765/health.")
            server_proc.terminate()
            return 1

        print("[Launcher] Python thermo server is ONLINE.")

    try:
        print(f"[Launcher] Launching Godot 4: {godot_exe.name}")
        result = subprocess.run([str(godot_exe), "--path", str(GODOT_PROJECT_DIR)], check=False)
        return int(result.returncode)
    finally:
        if started_server and server_proc is not None and server_proc.poll() is None:
            print("[Launcher] Shutting down Python thermo server...")
            server_proc.terminate()
            try:
                server_proc.wait(timeout=3.0)
            except subprocess.TimeoutExpired:
                server_proc.kill()


if __name__ == "__main__":
    raise SystemExit(main())
