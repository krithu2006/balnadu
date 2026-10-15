"""Receives real Flutter web review captures, restricted to named artifacts."""
import base64
import json
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

OUTPUT = Path(__file__).resolve().parents[1] / '.codex-review/comic_liquid_magnifier'
if '--refinement' in sys.argv:
    OUTPUT /= 'final_refinement'
if '--artwork-safety' in sys.argv:
    OUTPUT /= 'artwork_safety'
OUTPUT.mkdir(parents=True, exist_ok=True)


class Handler(BaseHTTPRequestHandler):
    def cors_headers(self):
        origin = self.headers.get('Origin', '')
        allowed = ('http://localhost:8876', 'http://127.0.0.1:8876')
        self.send_header('Access-Control-Allow-Origin', origin if origin in allowed else allowed[0])
        self.send_header('Access-Control-Allow-Methods', 'POST, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type')
        self.end_headers()

    def do_OPTIONS(self):
        self.send_response(204)
        self.cors_headers()

    def do_POST(self):
        name = self.path.lstrip('/')
        if '/' in name or '\\' in name or not name.endswith(('.png', '.json')):
            self.send_error(400)
            return
        size = int(self.headers.get('Content-Length', 0))
        if size <= 0 or size > 20_000_000:
            self.send_error(400)
            return
        data = json.loads(self.rfile.read(size))
        destination = OUTPUT / name
        if name.endswith('.png'):
            destination.write_bytes(base64.b64decode(data['png']))
        else:
            destination.write_text(json.dumps(data, indent=2), encoding='utf-8')
        self.send_response(200)
        self.cors_headers()
        self.wfile.write(b'ok')
        print(name, flush=True)


if __name__ == '__main__':
    HTTPServer(('127.0.0.1', 8877), Handler).serve_forever()
