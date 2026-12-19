"""Aplicacion de ejemplo: se sirve cuando el volumen no trae una aplicacion. Solo libreria estandar."""
import json
import os
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PYTHON = f"{sys.version_info.major}.{sys.version_info.minor}"

INDEX_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "index.html")
with open(INDEX_PATH, encoding="utf-8") as f:
    INDEX_HTML = f.read().replace("{{PYTHON}}", PYTHON).encode("utf-8")


class Handler(BaseHTTPRequestHandler):
    def _send(self, status, body, content_type):
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def _send_json(self, status, payload):
        self._send(status, json.dumps(payload).encode("utf-8"), "application/json")

    def do_GET(self):
        path = self.path.split("?", 1)[0]
        if path == "/":
            self._send(200, INDEX_HTML, "text/html; charset=utf-8")
        elif path == "/health":
            self._send_json(200, {"status": "ok", "python": PYTHON})
        else:
            self._send_json(404, {"status": "not_found"})

    do_HEAD = do_GET


if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8000"))
    ThreadingHTTPServer(("0.0.0.0", port), Handler).serve_forever()
