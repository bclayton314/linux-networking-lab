#!/usr/bin/env python3
"""Tiny Prometheus exporter for the Linux Networking Laboratory.

Metrics are active HTTP health probes, NOT per-request application instrumentation.
"""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from time import monotonic
from urllib.error import HTTPError, URLError
from urllib.request import urlopen

TARGETS = {"backend-a": "http://backend-a:8000/health",
           "backend-b": "http://backend-b:8000/health"}
PORT = 9100


def probe(url):
    started = monotonic()
    try:
        with urlopen(url, timeout=2) as response:
            healthy = 1 if response.status == 200 else 0
    except (HTTPError, URLError, TimeoutError, OSError):
        healthy = 0
    return healthy, monotonic() - started


def metrics():
    lines = [
        '# HELP lab_backend_up Whether an HTTP /health probe returned status 200 (1=yes, 0=no).',
        '# TYPE lab_backend_up gauge',
    ]
    observations = [(name, *probe(url)) for name, url in TARGETS.items()]
    for name, healthy, _ in observations:
        lines.append(f'lab_backend_up{{backend="{name}"}} {healthy}')
    lines += [
        '# HELP lab_backend_probe_duration_seconds Duration of the HTTP /health probe in seconds.',
        '# TYPE lab_backend_probe_duration_seconds gauge',
    ]
    for name, _, duration in observations:
        lines.append(f'lab_backend_probe_duration_seconds{{backend="{name}"}} {duration:.6f}')
    return ('\n'.join(lines) + '\n').encode('utf-8')


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path not in ('/metrics', '/metrics/'):
            self.send_error(404)
            return
        payload = metrics()
        self.send_response(200)
        self.send_header('Content-Type', 'text/plain; version=0.0.4; charset=utf-8')
        self.send_header('Content-Length', str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)


if __name__ == '__main__':
    print(f'Metrics exporter listening on 0.0.0.0:{PORT}', flush=True)
    ThreadingHTTPServer(('0.0.0.0', PORT), Handler).serve_forever()
