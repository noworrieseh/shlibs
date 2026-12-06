#!/usr/bin/env python3
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
"""The HTTP server of the lib/net/http/requests tests: test/support/http_server.py's handler with keep-alive
on for plain HTTP as well (requests reuses connections), and a few more paths:

  /drop             answers (keep-alive), then closes the connection without saying so
  /slow             answers after 2 seconds
  /cookie/set       Set-Cookie on a kept connection: sid (Path=/), scoped (Path=/only), sec (Secure)
  /cookie/clear     Set-Cookie: sid=; Max-Age=0
  /see-other        303 to /echo (POST becomes GET)
  /moved            301 to /echo (POST becomes GET)
  /temporary        307 to /echo (the method and body stay)
  /elsewhere        302 to http://127.0.0.1:PORT/echo (another host when the request was to localhost)
  /headers          every request header, one "name: value" line each, lower-case names
  /query            the query string
  /bytes?n=N        N bytes, i % 256 for i in 0..N-1 (NULs included); &chunked=1 in 1000-byte chunks

Usage: requests_server.py [--tls CERT KEY]; prints the port.
"""
import os
import sys
import time
from http.server import ThreadingHTTPServer
from urllib.parse import urlsplit

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import http_server  # noqa: E402


class Handler(http_server.Handler):
    keepalive = True

    def do_PATCH(self):
        self.handle_request(True)

    def do_DELETE(self):
        self.handle_request(True)

    def do_OPTIONS(self):
        self.handle_request(True)

    def handle_request(self, include_body):
        parts = urlsplit(self.path)
        path = parts.path
        if path == "/drop":
            self.send_body(200, b"dropping\n", {"Content-Type": "text/plain"}, include_body)
            self.wfile.flush()
            self.close_connection = True
        elif path == "/slow":
            time.sleep(2)
            self.send_body(200, b"slow\n", {"Content-Type": "text/plain"}, include_body)
        elif path == "/cookie/set":
            self.send_response(200)
            self.send_header("Set-Cookie", "sid=abc; Path=/; HttpOnly")
            self.send_header("Set-Cookie", "scoped=x; Path=/only")
            self.send_header("Set-Cookie", "sec=yes; Path=/; Secure")
            self.send_header("Set-Cookie", "bad=1; Domain=other.invalid")
            self.send_header("Content-Length", "0")
            self.end_headers()
        elif path == "/cookie/clear":
            self.send_response(200)
            self.send_header("Set-Cookie", "sid=; Path=/; Max-Age=0")
            self.send_header("Content-Length", "0")
            self.end_headers()
        elif path in ("/see-other", "/moved", "/temporary"):
            code = {"/see-other": 303, "/moved": 301, "/temporary": 307}[path]
            length = int(self.headers.get("Content-Length", "0") or 0)
            if length:
                self.rfile.read(length)
            self.send_body(code, b"", {"Location": "/echo"}, include_body)
        elif path == "/elsewhere":
            port = self.server.server_address[1]
            self.send_body(302, b"", {"Location": f"http://127.0.0.1:{port}/echo"}, include_body)
        elif path == "/headers":
            body = "".join(f"{k.lower()}: {v}\n" for k, v in self.headers.items()).encode()
            self.send_body(200, body, {"Content-Type": "text/plain"}, include_body)
        elif path == "/bytes":
            from urllib.parse import parse_qs
            q = parse_qs(parts.query)
            n = int(q.get("n", ["0"])[0])
            data = bytes(i % 256 for i in range(n))
            if q.get("chunked"):
                self.chunked([data[i:i + 1000] for i in range(0, n, 1000)], include_body)
            else:
                self.send_body(200, data, {"Content-Type": "application/octet-stream"}, include_body)
        elif path == "/query":
            self.send_body(200, (parts.query + "\n").encode(), {"Content-Type": "text/plain"}, include_body)
        else:
            super().handle_request(include_body)


def main():
    server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    if len(sys.argv) == 4 and sys.argv[1] == "--tls":
        import ssl
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        ctx.minimum_version = ssl.TLSVersion.TLSv1_3
        ctx.load_cert_chain(sys.argv[2], sys.argv[3])
        server.socket = ctx.wrap_socket(server.socket, server_side=True)
    print(server.server_address[1], flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
