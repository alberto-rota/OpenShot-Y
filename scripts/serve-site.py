#!/usr/bin/env python3
"""Serves site/ locally the way it's published: under /openshot/ (http://localhost:8642/openshot/).

    python3 scripts/serve-site.py [port] [--no-reload]

Open pages reload by themselves when a file in site/ changes. The reload snippet is added to
HTML only as it is served here; the files on disk and the published site are untouched.
"""
import functools
import http.server
import os
import sys
import time

SITE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "site")
PREFIX = "/openshot"
EVENTS = "/__reload"
RELOAD = "--no-reload" not in sys.argv
SNIPPET = (
    "<script>(() => { const es = new EventSource('" + EVENTS + "');"
    " es.onmessage = () => location.reload(); })();</script>"
).encode()


def site_version():
    """Newest modification time of any file in site/ (cheap enough to poll)."""
    newest = 0.0
    for root, _, files in os.walk(SITE):
        for name in files:
            try:
                newest = max(newest, os.stat(os.path.join(root, name)).st_mtime)
            except OSError:
                pass
    return newest


class Handler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path in ("/", PREFIX):
            self.send_response(302)
            self.send_header("Location", PREFIX + "/")
            self.end_headers()
            return
        if self.path == EVENTS and RELOAD:
            return self.stream_changes()
        if RELOAD and self.serve_html_with_reload():
            return
        super().do_GET()

    def translate_path(self, path):
        if path.startswith(PREFIX + "/"):
            path = path[len(PREFIX):]
        return super().translate_path(path)

    def end_headers(self):
        # Always fetch fresh files while developing.
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def serve_html_with_reload(self):
        path = self.translate_path(self.path.split("?", 1)[0].split("#", 1)[0])
        if os.path.isdir(path):
            path = os.path.join(path, "index.html")
        if not path.endswith(".html") or not os.path.isfile(path):
            return False
        with open(path, "rb") as f:
            body = f.read()
        i = body.rfind(b"</body>")
        body = body[:i] + SNIPPET + body[i:] if i >= 0 else body + SNIPPET
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
        return True

    def stream_changes(self):
        """Server-sent events: one message each time something in site/ changes."""
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.end_headers()
        seen = site_version()
        try:
            while True:
                time.sleep(0.4)
                now = site_version()
                if now != seen:
                    seen = now
                    time.sleep(0.1)          # let the editor finish writing
                    self.wfile.write(b"data: reload\n\n")
                else:
                    self.wfile.write(b": ping\n\n")   # notices closed tabs
                self.wfile.flush()
        except (BrokenPipeError, ConnectionResetError):
            pass

    def log_message(self, fmt, *args):
        if EVENTS not in (args[0] if args else ""):
            super().log_message(fmt, *args)


args = [a for a in sys.argv[1:] if not a.startswith("--")]
port = int(args[0]) if args else 8642
server = http.server.ThreadingHTTPServer(("127.0.0.1", port), functools.partial(Handler, directory=SITE))
server.daemon_threads = True
print(f"Serving http://localhost:{port}{PREFIX}/" + ("  (reloads on save)" if RELOAD else ""), flush=True)
server.serve_forever()
