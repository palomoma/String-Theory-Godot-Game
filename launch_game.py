"""Single-click launcher for String Theory: Thermal Frontiers.

Starts the local Python thermodynamic server if not already running,
waits for /health readiness, launches Godot 4, and cleanly shuts down
the server on exit (if this launcher started it).
"""

from __future__ import annotations

import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request

ROOT = Path(__file__).resolve().parent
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
            return bool(data.get("ok")), "campaign" if data.get("guitar_campaign") else str(data.get("engine", ""))
    except (urllib.error.URLError, TimeoutError, ValueError, OSError):
        return False, ""


def find_godot() -> Path | None:
    configured = os.environ.get("STRING_THEORY_GODOT")
    if configured:
        path = Path(shutil.which(configured) or configured)
        return path if path.is_file() else None
    for executable in ("godot4", "godot"):
        path = shutil.which(executable)
        if path:
            return Path(path)
    for candidate in GODOT_EXE_CANDIDATES:
        if candidate.is_file():
            return candidate
    return None


def _preferred_rendering_method() -> str:
    if "--compat" in sys.argv:
        return "gl_compatibility"
    if "--forward-plus" in sys.argv:
        return "forward_plus"
    appdata = os.environ.get("APPDATA", "")
    if appdata:
        save_p = Path(appdata) / "Godot" / "app_userdata" / "String Theory- Thermal Frontiers" / "savegame.json"
        if save_p.is_file():
            try:
                data = json.loads(save_p.read_text(encoding="utf-8"))
                q = int(data.get("graphics_quality", 1))
                return "gl_compatibility" if q <= 0 else "forward_plus"
            except Exception:
                pass
    return "forward_plus"


def main() -> int:
    godot_exe = find_godot()
    if godot_exe is None:
        print("[ERROR] Godot 4 was not found. Add it to PATH or set STRING_THEORY_GODOT to its executable.")
        return 1
    if not (GODOT_PROJECT_DIR / ".godot" / "global_script_class_cache.cfg").is_file():
        args = [str(godot_exe), "--headless", "--path", str(GODOT_PROJECT_DIR), "--editor", "--import", "--quit"]
        if subprocess.run(args, check=False).returncode != 0:
            print("[ERROR] Godot could not import the project.")
            return 1

    server_proc: subprocess.Popen[bytes] | None = None
    started_server = False

    ready, engine_tag = is_server_ready()
    if ready:
        if engine_tag != "campaign":
            print("[ERROR] An older Python server is on port 8765. Close the old game or its server terminal and retry.")
            return 1
        print("[Launcher] Python thermo server already running on http://127.0.0.1:8765.")
    else:
        print("[Launcher] Starting Python thermo server...")
        creationflags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        server_proc = subprocess.Popen(
            [sys.executable, "-m", "thermo_engine.server", "--host", "127.0.0.1", "--port", "8765"],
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

    rm = _preferred_rendering_method()
    try:
        print(f"[Launcher] Launching Godot 4 ({rm}): {godot_exe.name}")
        result = subprocess.run([str(godot_exe), "--path", str(GODOT_PROJECT_DIR), "--rendering-method", rm], check=False)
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
