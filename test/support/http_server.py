#!/usr/bin/env python3
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, format, *args):
        pass

    def do_GET(self):
        self.handle_request(True)

    def do_HEAD(self):
        self.handle_request(False)

    def do_POST(self):
        self.handle_request(True)

    def do_PUT(self):
        self.handle_request(True)

    def send_body(self, code, body, headers=None, include_body=True):
        self.send_response(code)
        for name, value in (headers or {}).items():
            self.send_header(name, value)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Connection", "close")
        self.end_headers()
        if include_body:
            self.wfile.write(body)
        self.close_connection = True

    def echo_body(self):
        length = int(self.headers.get("Content-Length", "0") or 0)
        body = self.rfile.read(length) if length else b""
        lines = [
            f"method={self.command}",
            f"path={urlsplit(self.path).path}",
            f"target={self.path}",
            f"body={body.decode('utf-8', 'replace')}",
        ]
        for name in (
            "Host",
            "Accept",
            "Connection",
            "Content-Type",
            "Content-Length",
            "X-Test",
            "Authorization",
            "Cookie",
            "User-Agent",
        ):
            value = self.headers.get(name)
            if value:
                lines.append(f"{name.lower()}={value}")
        return ("\n".join(lines) + "\n").encode()

    def chunked(self, parts, include_body=True, extensions=False, trailer=False):
        self.send_response(200)
        self.send_header("Transfer-Encoding", "chunked")
        self.send_header("Connection", "close")
        self.end_headers()
        if include_body:
            for part in parts:
                suffix = b";foo=bar" if extensions else b""
                self.wfile.write(f"{len(part):x}".encode() + suffix + b"\r\n" + part + b"\r\n")
            self.wfile.write(b"0\r\n")
            if trailer:
                self.wfile.write(b"X-Trailer: yes\r\n")
            self.wfile.write(b"\r\n")
        self.close_connection = True

    def handle_request(self, include_body):
        path = urlsplit(self.path).path
        port = self.server.server_address[1]

        if path == "/":
            self.send_body(200, b"hello from bashcurl tests\n", {"Content-Type": "text/plain"}, include_body)
        elif path == "/cookies/set":
            self.send_response(200)
            self.send_header("Set-Cookie", "sid=abc; Path=/; HttpOnly")
            self.send_header("Set-Cookie", "limited=x; Path=/only")
            self.send_header("Set-Cookie", "secure=yes; Path=/; Secure")
            self.send_header("Content-Length", "0")
            self.send_header("Connection", "close")
            self.end_headers()
            self.close_connection = True
        elif path in ("/echo", "/only/echo"):
            self.send_body(200, self.echo_body(), {"Content-Type": "text/plain"}, include_body)
        elif path == "/final":
            self.send_body(200, b"final\n", {"Content-Type": "text/plain"}, include_body)
        elif path == "/a/b/final":
            self.send_body(200, b"relative final\n", {"Content-Type": "text/plain"}, include_body)
        elif path == "/redirect":
            self.send_body(302, b"", {"Location": "/final"}, include_body)
        elif path == "/redirect/relative":
            self.send_body(302, b"", {"Location": "final"}, include_body)
        elif path == "/a/b/redirect":
            self.send_body(302, b"", {"Location": "final"}, include_body)
        elif path == "/redirect/absolute":
            self.send_body(302, b"", {"Location": f"http://127.0.0.1:{port}/final"}, include_body)
        elif path == "/redirect/scheme-relative":
            self.send_body(302, b"", {"Location": f"//127.0.0.1:{port}/final"}, include_body)
        elif path == "/redirect/loop":
            self.send_body(302, b"", {"Location": "/redirect/loop"}, include_body)
        elif path == "/redirect/no-location":
            self.send_body(302, b"", None, include_body)
        elif path == "/status/404":
            self.send_body(404, b"not found\n", {"Content-Type": "text/plain"}, include_body)
        elif path == "/status/500":
            self.send_body(500, b"server error\n", {"Content-Type": "text/plain"}, include_body)
        elif path == "/empty":
            self.send_body(200, b"", {"Content-Type": "text/plain"}, include_body)
        elif path == "/binary":
            self.send_body(200, bytes([0, 1, 2, 255, 65, 0]), {"Content-Type": "application/octet-stream"}, include_body)
        elif path == "/chunked":
            self.chunked([b"chunked-", b"body"], include_body)
        elif path == "/chunked-ext":
            self.chunked([b"chunked-", b"body"], include_body, extensions=True, trailer=True)
        elif path == "/bad-chunk":
            self.send_response(200)
            self.send_header("Transfer-Encoding", "chunked")
            self.send_header("Connection", "close")
            self.end_headers()
            self.wfile.write(b"ZZ\r\nnope\r\n0\r\n\r\n")
            self.close_connection = True
        elif path == "/truncated-chunk":
            self.send_response(200)
            self.send_header("Transfer-Encoding", "chunked")
            self.send_header("Connection", "close")
            self.end_headers()
            self.wfile.write(b"a\r\nabc")
            self.close_connection = True
        elif path == "/close":
            self.close_connection = True
        elif path == "/malformed-status":
            self.wfile.write(b"BROKEN\r\n\r\n")
            self.close_connection = True
        elif path == "/informational":
            self.wfile.write(b"HTTP/1.1 103 Early Hints\r\nLink: </style.css>; rel=preload\r\n\r\n")
            self.send_body(200, b"after hints\n", {"Content-Type": "text/plain"}, include_body)
        elif path == "/upgrade":
            self.wfile.write(b"HTTP/1.1 101 Switching Protocols\r\nConnection: Upgrade\r\nUpgrade: test\r\n\r\n")
            self.close_connection = True
        elif path == "/length-mismatch":
            self.wfile.write(b"HTTP/1.1 200 OK\r\nContent-Length: 8\r\nConnection: close\r\n\r\nshort")
            self.close_connection = True
        elif path == "/no-content":
            self.wfile.write(b"HTTP/1.1 204 No Content\r\nContent-Length: 5\r\nConnection: close\r\n\r\nabcde")
            self.close_connection = True
        elif path == "/delay":
            import time
            time.sleep(0.5)
            self.send_body(200, b"delayed\n", {"Content-Type": "text/plain"}, include_body)
        elif path == "/no-content-length":
            self.send_response(200)
            self.send_header("Connection", "close")
            self.end_headers()
            if include_body:
                self.wfile.write(b"close-delimited body\n")
            self.close_connection = True
        else:
            self.send_body(404, b"unknown path\n", {"Content-Type": "text/plain"}, include_body)


def main():
    server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    print(server.server_address[1], flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
