#!/usr/bin/env python3
"""UI-1 clickable prototype server for the media room (docs/ui-roadmap.md).

Serves the kiosk, TV and phone pages and keeps them in step: the kiosk page owns the flow and posts its state
here; the TV page and phones wait for changes (long poll). Standard library only; the state lives in memory
(a restart starts the room fresh). Not the app: UI-2 rebuilds this in FastAPI.

    python3 serve.py [--port 8000] [--host 0.0.0.0]

Pages: /kiosk (the desk monitor), /tv (the room TV), /agree?seat=N (a phone agreeing to be recorded),
/phone (the creator's review page). Only the kiosk, from this computer, may change the flow; phones may only
agree or approve.
"""
import argparse
import ipaddress
import json
import secrets
import mimetypes
import os
import shutil
import socket
import subprocess
import threading
import time
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, quote, urlsplit

HERE = os.path.dirname(os.path.abspath(__file__))
STATIC = os.path.join(HERE, 'static')
PAGES = {'/kiosk': 'kiosk.html', '/tv': 'tv.html', '/phone': 'phone.html', '/agree': 'agree.html'}
MAX_BODY = 256 * 1024
POLL_WAIT = 25  # seconds a long poll waits for a change

mimetypes.add_type('font/woff2', '.woff2')
mimetypes.add_type('text/javascript', '.js')


def fresh_state():
    return {'screen': 'home', 'mode': 'conversation', 'people': [], 'script': '', 'check': {'i': 0, 'nudge': False},
            'rec': {'start': 0, 'elapsed': 0, 'q': 0, 'partAt': 0}, 'watching': None, 'approved': False}


class Room:
    """The shared state and its version; waiters wake on every change."""

    def __init__(self):
        self.cond = threading.Condition()
        self.run = secrets.token_hex(4)   # changes on every start, so pages notice a restart
        self.v = 1
        self.state = fresh_state()

    def snapshot(self):
        with self.cond:
            return {'v': self.v, 'run': self.run, 'state': self.state}

    def wait(self, since):
        deadline = time.monotonic() + POLL_WAIT
        with self.cond:
            while self.v == since:
                left = deadline - time.monotonic()
                if left <= 0:
                    break
                self.cond.wait(left)
            return {'v': self.v, 'run': self.run, 'state': self.state}

    def replace(self, state):
        with self.cond:
            self.state = state
            self.v += 1
            self.cond.notify_all()
            return self.v

    def change(self, fn):
        with self.cond:
            fn(self.state)
            self.v += 1
            self.cond.notify_all()
            return self.v


ROOM = Room()


def lan_address():
    """The address phones on the room's network use to reach this computer (no packet is sent)."""
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.connect(('192.0.2.1', 9))
            return s.getsockname()[0]
    except OSError:
        return '127.0.0.1'


def qr_host():
    """What the QR codes put before the port: this computer's mDNS name (`mediaroom.local`), so a changed DHCP
    address does not break them. MEDIAROOM_QR_HOST overrides it (a name or an address); with no usable hostname
    it falls back to the raw address."""
    forced = os.environ.get('MEDIAROOM_QR_HOST', '').strip()
    if forced:
        return forced
    name = socket.gethostname().split('.')[0].strip().lower()
    if name and name != 'localhost' and all(c.isalnum() or c == '-' for c in name):
        return f'{name}.local'
    return lan_address()


class Handler(BaseHTTPRequestHandler):
    server_version = 'mediaroom-prototype'

    def log_message(self, fmt, *args):  # quiet: only errors reach the journal
        pass

    def local(self):
        return ipaddress.ip_address(self.client_address[0]).is_loopback

    def send_bytes(self, body, ctype, status=HTTPStatus.OK, extra=None):
        self.send_response(status)
        self.send_header('Content-Type', ctype)
        self.send_header('Content-Length', str(len(body)))
        self.send_header('Cache-Control', 'no-store')
        for k, v in (extra or {}).items():
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(body)

    def send_json(self, obj, status=HTTPStatus.OK):
        self.send_bytes(json.dumps(obj).encode(), 'application/json', status)

    def fail(self, status, msg):
        self.send_json({'error': msg}, status)

    def read_json(self):
        n = int(self.headers.get('Content-Length') or 0)
        if n <= 0 or n > MAX_BODY:
            raise ValueError('body missing or too large')
        return json.loads(self.rfile.read(n))

    def send_file(self, path):
        real = os.path.realpath(path)
        if not real.startswith(STATIC + os.sep) or not os.path.isfile(real):
            return self.fail(HTTPStatus.NOT_FOUND, 'not found')
        with open(real, 'rb') as f:
            body = f.read()
        ctype = mimetypes.guess_type(real)[0] or 'application/octet-stream'
        if ctype.startswith('text/'):
            ctype += '; charset=utf-8'
        self.send_bytes(body, ctype)

    def do_GET(self):
        url = urlsplit(self.path)
        q = parse_qs(url.query)
        if url.path == '/':
            return self.send_bytes(b'', 'text/plain', HTTPStatus.FOUND, {'Location': '/kiosk'})
        if url.path in PAGES:
            return self.send_file(os.path.join(STATIC, PAGES[url.path]))
        if url.path.startswith('/static/'):
            return self.send_file(os.path.join(STATIC, url.path[len('/static/'):]))
        if url.path == '/api/state':
            since = q.get('v', [None])[0]
            if since is None:
                return self.send_json(ROOM.snapshot())
            try:
                return self.send_json(ROOM.wait(int(since)))
            except ValueError:
                return self.fail(HTTPStatus.BAD_REQUEST, 'v must be a number')
        if url.path == '/api/qr':
            return self.qr(q.get('path', ['/'])[0])
        return self.fail(HTTPStatus.NOT_FOUND, 'not found')

    def qr(self, path):
        """An SVG QR code for this computer's address on the room network plus path (needs qrencode)."""
        if not path.startswith('/') or len(path) > 200:
            return self.fail(HTTPStatus.BAD_REQUEST, 'bad path')
        target = f'http://{qr_host()}:{self.server.server_port}{quote(path, safe="/?=&")}'
        exe = shutil.which('qrencode')
        if not exe:
            return self.fail(HTTPStatus.NOT_IMPLEMENTED, 'qrencode is not installed')
        svg = subprocess.run([exe, '-t', 'SVG', '-m', '0', '-l', 'M', '--rle', '-o', '-', target],
                             capture_output=True, timeout=5, check=True).stdout
        self.send_bytes(svg, 'image/svg+xml', extra={'X-Target': target})

    def do_POST(self):
        url = urlsplit(self.path)
        try:
            body = self.read_json()
        except (ValueError, json.JSONDecodeError) as e:
            return self.fail(HTTPStatus.BAD_REQUEST, str(e))
        if url.path == '/api/state':
            if not self.local():
                return self.fail(HTTPStatus.FORBIDDEN, 'only the kiosk changes the flow')
            if not isinstance(body, dict):
                return self.fail(HTTPStatus.BAD_REQUEST, 'body must be an object')
            if body.get('reset'):
                return self.send_json({'v': ROOM.replace(fresh_state()), 'run': ROOM.run})
            if not isinstance(body.get('state'), dict):
                return self.fail(HTTPStatus.BAD_REQUEST, 'state missing')
            return self.send_json({'v': ROOM.replace(body['state']), 'run': ROOM.run})
        if url.path == '/api/agree':
            seat = body.get('seat') if isinstance(body, dict) else None
            parent = str(body.get('parentEmail') or '')[:200] if isinstance(body, dict) else ''

            def agree(s):
                if not isinstance(seat, int) or not 0 <= seat < len(s['people']):
                    raise LookupError
                p = s['people'][seat]
                p['agreed'] = True
                if body.get('under18'):
                    p['under18'] = True
                    p['parentEmail'] = parent
            try:
                return self.send_json({'v': ROOM.change(agree)})
            except LookupError:
                return self.fail(HTTPStatus.NOT_FOUND, 'no one at that seat')
        if url.path == '/api/approve':
            return self.send_json({'v': ROOM.change(lambda s: s.update(approved=True))})
        return self.fail(HTTPStatus.NOT_FOUND, 'not found')


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('--host', default='0.0.0.0', help='0.0.0.0 lets phones on the room network in (default)')
    ap.add_argument('--port', type=int, default=8000)
    a = ap.parse_args()
    srv = ThreadingHTTPServer((a.host, a.port), Handler)
    srv.daemon_threads = True
    print(f'media room prototype on http://{a.host}:{a.port}/kiosk (phones: http://{lan_address()}:{a.port})', flush=True)
    srv.serve_forever()


if __name__ == '__main__':
    main()
