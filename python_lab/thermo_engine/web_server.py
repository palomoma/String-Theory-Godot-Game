"""Serve the Godot Web export and its Python simulation from one origin."""

from collections import OrderedDict
from functools import partial
from http import HTTPStatus
from http.cookies import CookieError, SimpleCookie
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import os
from pathlib import Path
import secrets
import threading
import time
from urllib.parse import urlsplit

from .server import ChamberState, ThermoHandler

SESSION_COOKIE = "thermal_session"
GET_ROUTES = {"/api/health", "/api/catalog"}
POST_ROUTES = {"/api/reset", "/api/step", "/api/retune", "/api/mission2/start",
               "/api/mission2/retune", "/api/campaign/guitar"}
SESSION_IDLE_SECONDS = 60 * 60
MAX_SESSIONS = 256
MAX_REQUEST_BYTES = 16_384


class ChamberSessions:
    # isolates browser player sessions
    def __init__(self):
        self._states = OrderedDict()
        self._lock = threading.Lock()

    def get(self, token):
        now = time.monotonic()
        with self._lock:
            while self._states and next(iter(self._states.values()))[0] < now - SESSION_IDLE_SECONDS:
                self._states.popitem(last=False)
            existing = self._states.pop(token, None)
            if existing is not None:
                state = existing[1]
            else:
                if len(self._states) >= MAX_SESSIONS:
                    self._states.popitem(last=False)
                token = secrets.token_urlsafe(24)
                state = ChamberState()
            self._states[token] = (now, state)
        return token, state


class WebHandler(ThermoHandler, SimpleHTTPRequestHandler):
    protocol_version = "HTTP/1.0"
    extensions_map = {**SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm"}

    def setup(self):
        self.request.settimeout(10)
        super().setup()

    def end_headers(self):
        if self.path.startswith("/api/") or getattr(self, "_api_request", False):
            self.send_header("Cache-Control", "no-store")
        else:
            self.send_header("Cache-Control", "no-cache")
        cookie = getattr(self, "_session_cookie", None)
        if cookie:
            self.send_header("Set-Cookie", cookie)
        super().end_headers()

    def _select_session(self):
        # loads or creates session cookie
        jar = SimpleCookie()
        try:
            jar.load(self.headers.get("Cookie", ""))
        except CookieError:
            jar.clear()
        current = jar.get(SESSION_COOKIE)
        old_token = current.value if current else ""
        token, self.state = self.server.sessions.get(old_token)
        if token != old_token:
            secure = "; Secure" if self.headers.get("X-Forwarded-Proto") == "https" else ""
            self._session_cookie = f"{SESSION_COOKIE}={token}; Path=/api/; HttpOnly; SameSite=Strict{secure}"

    def do_GET(self):
        # serves static game or API
        self.path = urlsplit(self.path).path
        if self.path == "/ready":
            self._send_json(200, {"ok": True})
        elif self.path in GET_ROUTES:
            self._api_request = True
            self._select_session()
            self.path = self.path.removeprefix("/api")
            ThermoHandler.do_GET(self)
        elif self.path.startswith("/api/"):
            self._send_json(404, {"error": "Unknown endpoint"})
        else:
            SimpleHTTPRequestHandler.do_GET(self)

    def do_POST(self):
        # routes JSON API POST calls
        self.path = urlsplit(self.path).path
        if self.path not in POST_ROUTES:
            self._send_json(404, {"error": "Unknown endpoint"})
            return
        if self.headers.get_content_type() != "application/json":
            self._send_json(415, {"error": "Send an application/json request"})
            return
        try:
            length = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            length = 0
        if not 0 < length <= MAX_REQUEST_BYTES:
            self._send_json(413, {"error": "Invalid request body size"})
            return
        self._api_request = True
        self._select_session()
        self.path = self.path.removeprefix("/api")
        ThermoHandler.do_POST(self)

    def list_directory(self, path):
        self.send_error(HTTPStatus.NOT_FOUND)
        return None


def main():
    # starts threaded web and API
    project_root = Path(__file__).resolve().parents[2]
    build = Path(os.environ.get("WEB_BUILD_DIR", project_root / "web_build"))
    if not (build / "index.html").is_file():
        raise SystemExit(f"Missing {build / 'index.html'}. Export the Godot Web build first.")
    address = (os.environ.get("HOST", "127.0.0.1"), int(os.environ.get("PORT", "8080")))
    with ThreadingHTTPServer(address, partial(WebHandler, directory=build)) as server:
        server.sessions = ChamberSessions()
        print(f"Thermal Frontiers browser server on port {server.server_port}", flush=True)
        server.serve_forever()


if __name__ == "__main__":
    main()
