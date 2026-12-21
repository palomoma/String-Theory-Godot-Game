"""Check that the browser gateway serves the Web build and isolates guitar state."""

from functools import partial
from http.cookiejar import CookieJar
from http.server import ThreadingHTTPServer
import json
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Thread
import unittest
from urllib.error import HTTPError
from urllib.request import HTTPCookieProcessor, Request, build_opener

from thermo_engine.web_server import ChamberSessions, WebHandler


class WebGameTest(unittest.TestCase):
    def test_web_assets_and_isolated_guitar_sessions(self):
        with TemporaryDirectory() as directory:
            build = Path(directory)
            # Exercise the gateway independently of the Godot export toolchain.
            (build / "index.html").write_text("<title>Thermal Frontiers</title>", encoding="utf-8")
            (build / "index.wasm").write_bytes(b"\x00asm")
            with ThreadingHTTPServer(("127.0.0.1", 0), partial(WebHandler, directory=directory)) as server:
                server.sessions = ChamberSessions()
                thread = Thread(target=server.serve_forever, daemon=True)
                thread.start()
                url = f"http://127.0.0.1:{server.server_port}"
                first = build_opener(HTTPCookieProcessor(CookieJar()))
                other = build_opener(HTTPCookieProcessor(CookieJar()))

                def request(client, path, payload=None):
                    headers = {"Content-Type": "application/json"} if payload is not None else {}
                    body = json.dumps(payload).encode() if payload is not None else None
                    return client.open(Request(url + path, body, headers), timeout=4)

                def json_request(client, path, payload=None):
                    with request(client, path, payload) as response:
                        return json.load(response)

                try:
                    with request(first, "/") as response:
                        self.assertIn(b"Thermal Frontiers", response.read())
                    with request(first, "/index.wasm") as response:
                        self.assertEqual(response.headers.get_content_type(), "application/wasm")
                    self.assertTrue(json_request(first, "/ready")["ok"])
                    self.assertTrue(json_request(first, "/api/health")["guitar_campaign"])
                    self.assertTrue(json_request(other, "/api/health")["guitar_campaign"])
                    default = json_request(first, "/api/mission2/start", {})["strings"][0]["cents"]
                    other_start = json_request(other, "/api/mission2/start", {})["strings"][0]["cents"]
                    adjustment = {"string_index": 0, "delta_cents": 10}
                    adjusted = json_request(first, "/api/mission2/retune", adjustment)
                    self.assertNotEqual(default, adjusted["strings"][0]["cents"])
                    idle = json_request(other, "/api/mission2/retune", {**adjustment, "delta_cents": 0})
                    self.assertEqual(other_start, idle["strings"][0]["cents"])
                    frozen = json_request(first, "/api/campaign/guitar", {"action": "mount", "mission": 3})
                    heat = json_request(other, "/api/campaign/guitar", {"action": "mount", "mission": 4})
                    self.assertNotEqual(frozen["session"], heat["session"])
                    reading = json_request(first, "/api/campaign/guitar", {
                        "action": "pluck", "session": frozen["session"], "index": 0,
                    })
                    self.assertTrue(reading["can_start"])
                    with self.assertRaises(HTTPError) as error:
                        json_request(other, "/api/campaign/guitar", {
                            "action": "pluck", "session": frozen["session"], "index": 0,
                        })
                    self.assertEqual(error.exception.code, 400)
                finally:
                    server.shutdown()
                    thread.join()
