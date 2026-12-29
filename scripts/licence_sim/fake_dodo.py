#!/usr/bin/env python3
"""The local licence server for File Florist testing: a stand-in for Dodo
Payments on 127.0.0.1. Speaks exactly the API the app's LicenceServer uses
(POST licenses/activate | licenses/validate | licenses/deactivate).

Usage: fake_dodo.py [port]   (default 8765)
"""
import json
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer

ACTIVATION = {
    "license_key_instance_id": "ffsim-instance-0001",
    "product": {"name": "File Florist Pro"},
    "customer": {"name": "Test User", "email": "test@example.com"},
}


class Handler(BaseHTTPRequestHandler):
    def _send(self, obj, status=200):
        body = json.dumps(obj).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        length = int(self.headers.get("Content-Length") or 0)
        try:
            req = json.loads(self.rfile.read(length) or b"{}")
        except json.JSONDecodeError:
            req = {}
        path = self.path.split("?")[0].rstrip("/")
        print(f"[fake_dodo] POST {path} {req}", flush=True)
        if path.endswith("/licenses/activate"):
            # Like the real store, an empty / stub key is no key: 404 → the
            # app's .notFound. (Run 52371315601: the rebuilt's focused field
            # got a bare Return, activate('') was POSTed and the old
            # accept-anything fake UNLOCKED the rebuilt with no key at all.)
            key = str(req.get("license_key") or "").strip()
            if len(key) < 8:
                print(f"[fake_dodo] REJECT activate key={key!r}", flush=True)
                self._send({"error": "license not found"}, 404)
            else:
                self._send(ACTIVATION)
        elif path.endswith("/licenses/validate"):
            self._send({"valid": True})
        elif path.endswith("/licenses/deactivate"):
            self._send({"ok": True})
        else:
            self._send({"error": "unknown endpoint"}, 404)

    def do_GET(self):
        self._send({"service": "fake-dodo", "ok": True})

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
    print(f"[fake_dodo] listening on 127.0.0.1:{port}", flush=True)
    HTTPServer(("127.0.0.1", port), Handler).serve_forever()
