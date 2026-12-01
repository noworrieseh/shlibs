#!/usr/bin/env python3
import select
import socket
import sys
import time

mode, port_file = sys.argv[1:3]
capture_file = sys.argv[3] if len(sys.argv) > 3 else None
server = socket.socket()
server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
server.bind(("127.0.0.1", 0))
server.listen(1)
server.settimeout(4)
with open(port_file, "w", encoding="ascii") as port_out:
    port_out.write(str(server.getsockname()[1]))
conn, _ = server.accept()
with conn:
    conn.settimeout(4)
    if mode == "exchange":
        request = bytearray()
        while b"request-end" not in request:
            block = conn.recv(4096)
            if not block:
                break
            request.extend(block)
        conn.sendall(b"\x00net-response\xff")
    elif mode == "delayed_response":
        request = bytearray()
        while b"request-end" not in request:
            block = conn.recv(4096)
            if not block:
                break
            request.extend(block)
        time.sleep(0.5)
        try:
            conn.sendall(b"late-response")
        except OSError:
            pass
    elif mode == "read_exact":
        conn.sendall(b"\x00A\xff")
    elif mode == "records":
        # two TLS-like records in one write: a reader that takes more than it asked for loses the rest
        conn.sendall(b"\x16\x03\x03\x00\x02\x00\xff" + b"\x17\x03\x03\x00\x03abc")
        time.sleep(0.3)
    elif mode == "stall":
        time.sleep(3)
    elif mode == "capture_request":
        request = bytearray()
        while True:
            block = conn.recv(4096)
            if not block:
                break
            request.extend(block)
        with open(capture_file, "wb") as captured:
            captured.write(request)
    elif mode == "connect_proxy":
        # one HTTP CONNECT, then a byte pump: enough for a client that uses ext.tcp.forward.
        # A pure-shell TLS handshake can be slow in bash 3 and dash, so allow it room between records.
        conn.settimeout(15)
        head = bytearray()
        while b"\r\n\r\n" not in head:
            block = conn.recv(4096)
            if not block:
                break
            head.extend(block)
        first = bytes(head).split(b"\r\n", 1)[0].decode("ascii", "replace")
        parts = first.split()
        if len(parts) != 3 or parts[0].upper() != "CONNECT" or ":" not in parts[1]:
            conn.sendall(b"HTTP/1.1 400 Bad Request\r\n\r\n")
        else:
            host, port = parts[1].rsplit(":", 1)
            host = host.strip("[]")
            upstream = socket.create_connection((host, int(port)), 15)
            upstream.settimeout(15)
            conn.sendall(b"HTTP/1.1 200 Connection established\r\n\r\n")
            pair = [conn, upstream]
            while pair:
                readable, _, _ = select.select(pair, [], [], 15)
                if not readable:
                    break
                for side in readable:
                    block = side.recv(65536)
                    if not block:
                        pair = []
                        break
                    (upstream if side is conn else conn).sendall(block)
            upstream.close()
server.close()
