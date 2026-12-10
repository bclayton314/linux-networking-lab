
#!/usr/bin/env python3

import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

BACKEND_ID = os.environ.get("BACKEND_ID", "unknown")
PORT = 8000


class Handler(BaseHTTPRequestHandler):

    def respond(self, include_body):
        path = self.path.split("?", 1)[0]

        if path not in ("/", "/health"):
            status, body = 404, "Not found\n"
        elif path == "/health":
            status, body = 200, "ok\n"
        else:
            status, body = 200, f"Response from {BACKEND_ID}\n"

        payload = body.encode("utf-8")

        self.send_response(status)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("Content-Length", str(len(payload)))
        self.send_header("X-Backend-ID", BACKEND_ID)
        self.end_headers()

        if include_body:
            self.wfile.write(payload)

    def do_GET(self):
        self.respond(True)

    def do_HEAD(self):
        self.respond(False)


if __name__ == "__main__":
    print(f"Starting {BACKEND_ID} on port {PORT}", flush=True)

    ThreadingHTTPServer(
        ("0.0.0.0", PORT),
        Handler
    ).serve_forever()
