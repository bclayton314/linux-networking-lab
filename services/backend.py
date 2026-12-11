#!/usr/bin/env python3
"""Demo HTTP backend with bounded-label Prometheus request instrumentation."""
import os
import time
from collections import defaultdict
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from threading import Lock
from urllib.parse import urlsplit

BACKEND_ID = os.environ.get('BACKEND_ID', 'unknown')
PORT = 8000
BUCKETS = (0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1.0, 2.5)
_lock = Lock()
_requests = defaultdict(int)  # (method, route, status) -> count
_hist_buckets = [0] * (len(BUCKETS) + 1)  # last bucket is +Inf
_hist_sum = 0.0
_hist_count = 0


def observe(method, route, status, duration):
    global _hist_sum, _hist_count
    with _lock:
        _requests[(method, route, status)] += 1
        _hist_count += 1
        _hist_sum += duration
        for i, upper in enumerate(BUCKETS):
            if duration <= upper:
                _hist_buckets[i] += 1
        _hist_buckets[-1] += 1


def metrics_text():
    with _lock:
        counts = dict(_requests)
        buckets = list(_hist_buckets)
        total = _hist_count
        elapsed_sum = _hist_sum
    lines = [
        '# HELP lab_http_requests_total HTTP requests handled by this backend, excluding /metrics.',
        '# TYPE lab_http_requests_total counter',
    ]
    for (method, route, status), count in sorted(counts.items()):
        lines.append(
            f'lab_http_requests_total{{backend="{BACKEND_ID}",method="{method}",route="{route}",status="{status}"}} {count}'
        )
    lines += [
        '# HELP lab_http_request_duration_seconds Duration of backend HTTP requests, excluding /metrics.',
        '# TYPE lab_http_request_duration_seconds histogram',
    ]
    for i, upper in enumerate(BUCKETS):
        lines.append(f'lab_http_request_duration_seconds_bucket{{backend="{BACKEND_ID}",le="{upper:g}"}} {buckets[i]}')
    lines.append(f'lab_http_request_duration_seconds_bucket{{backend="{BACKEND_ID}",le="+Inf"}} {buckets[-1]}')
    lines.append(f'lab_http_request_duration_seconds_sum{{backend="{BACKEND_ID}"}} {elapsed_sum:.9f}')
    lines.append(f'lab_http_request_duration_seconds_count{{backend="{BACKEND_ID}"}} {total}')
    return ('\n'.join(lines) + '\n').encode('utf-8')


class Handler(BaseHTTPRequestHandler):
    def respond(self, include_body):
        started = time.perf_counter()
        path = urlsplit(self.path).path
        if path == '/metrics':
            payload = metrics_text()
            self.send_response(200)
            self.send_header('Content-Type', 'text/plain; version=0.0.4; charset=utf-8')
            self.send_header('Content-Length', str(len(payload)))
            self.end_headers()
            if include_body:
                self.wfile.write(payload)
            return

        route = path if path in ('/', '/health') else '/other'
        if path == '/':
            status, body = 200, f'Response from {BACKEND_ID}\n'
        elif path == '/health':
            status, body = 200, 'ok\n'
        else:
            status, body = 404, 'Not found\n'
        payload = body.encode('utf-8')
        try:
            self.send_response(status)
            self.send_header('Content-Type', 'text/plain; charset=utf-8')
            self.send_header('Content-Length', str(len(payload)))
            self.send_header('X-Backend-ID', BACKEND_ID)
            self.end_headers()
            if include_body:
                self.wfile.write(payload)
        finally:
            observe(self.command, route, status, time.perf_counter() - started)

    def do_GET(self):
        self.respond(True)

    def do_HEAD(self):
        self.respond(False)


if __name__ == '__main__':
    print(f'Starting {BACKEND_ID} on port {PORT} (with /metrics)', flush=True)
    ThreadingHTTPServer(('0.0.0.0', PORT), Handler).serve_forever()
