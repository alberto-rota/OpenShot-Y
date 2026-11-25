#!/usr/bin/env python3
"""Serves site/ locally the way it's published: under /openshot/ (http://localhost:8642/openshot/)."""
import functools
import http.server
import os
import sys

SITE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "site")
PREFIX = "/openshot"


class Handler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path in ("/", PREFIX):
            self.send_response(302)
            self.send_header("Location", PREFIX + "/")
            self.end_headers()
            return
        super().do_GET()

    def translate_path(self, path):
        if path.startswith(PREFIX + "/"):
            path = path[len(PREFIX):]
        return super().translate_path(path)


port = int(sys.argv[1]) if len(sys.argv) > 1 else 8642
server = http.server.ThreadingHTTPServer(("127.0.0.1", port), functools.partial(Handler, directory=SITE))
print(f"Serving http://localhost:{port}{PREFIX}/")
server.serve_forever()
