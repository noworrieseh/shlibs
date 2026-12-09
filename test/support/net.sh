# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# (not a test) helpers for tests that need a local server; they use python3, and skip without it.
#
#   net_fixture MODE          start test/support/net_fixture.py MODE (one connection), port in NET_PORT;
#                             MODE: exchange, delayed_response, read_exact, stall, capture_request
#                             (the request is then in $NET_CAPTURE), connect_proxy (one HTTP CONNECT,
#                             then a byte pump, for tests of proxies; the CONNECT head is in $NET_CAPTURE),
#                             and answers to one CONNECT for the shell engine's proxy code: connect_refuse
#                             (407), connect_eof (none), connect_headers (200 with many header lines),
#                             connect_tail (200, then tunnel bytes at once), connect_bare_lf (head ended by LFs)
#   http_server               start test/support/http_server.py, port in HTTP_PORT
#   https_server CERT KEY     the same over TLS 1.3 (skipped where python3 has no TLS 1.3), keep-alive, port in HTTPS_PORT
#   servers_stop              stop them (call it from teardown)

net_have_python() { command -v python3 >/dev/null 2>&1; }

# net_have_tls13: status 0 when python3's ssl can serve TLS 1.3.  These servers and the shell TLS engine
# speak TLS 1.3; python3 linked against an older OpenSSL/LibreSSL cannot set that minimum version.
# On this Mac, /opt/homebrew/bin/python3 works; the first python3 on PATH (LibreSSL) does not.
net_have_tls13() {
    net_have_python || return 1
    python3 -c 'import ssl; c = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.minimum_version = ssl.TLSVersion.TLSv1_3' >/dev/null 2>&1
}

net_fixture() {
    NET_PORTFILE=$TEST_DIR/net.port
    NET_CAPTURE=$TEST_DIR/net.capture
    rm -f "$NET_PORTFILE"
    python3 "$TEST_ROOT/test/support/net_fixture.py" "$1" "$NET_PORTFILE" "$NET_CAPTURE" >/dev/null 2>&1 &
    NET_PID=$!
    t_track "$NET_PID"
    __n=0
    while [ "$__n" -lt 1500 ]; do
        if [ -s "$NET_PORTFILE" ]; then
            NET_PORT=$(cat "$NET_PORTFILE")
            return 0
        fi
        sleep 0.02
        __n=$((__n + 1))
    done
    return 1
}

http_server() {
    HTTP_PORTFILE=$TEST_DIR/http.port
    rm -f "$HTTP_PORTFILE"   # a stale file would read as a started server
    python3 -u "$TEST_ROOT/test/support/http_server.py" >"$HTTP_PORTFILE" 2>/dev/null &
    HTTP_PID=$!
    t_track "$HTTP_PID"
    __n=0
    while [ "$__n" -lt 1500 ]; do
        if [ -s "$HTTP_PORTFILE" ]; then
            HTTP_PORT=$(head -1 "$HTTP_PORTFILE")
            return 0
        fi
        sleep 0.02
        __n=$((__n + 1))
    done
    return 1
}

# https_server CERT KEY: test/support/http_server.py over TLS 1.3 with keep-alive, port in HTTPS_PORT;
# skipped when python3's ssl cannot do TLS 1.3
https_server() {
    if ! net_have_tls13; then
        skip_on "$TEST_SHELL" "python3's ssl has no TLS 1.3"
        return 1
    fi
    HTTPS_PORTFILE=$TEST_DIR/https.port
    rm -f "$HTTPS_PORTFILE"
    python3 -u "$TEST_ROOT/test/support/http_server.py" --tls "$1" "$2" >"$HTTPS_PORTFILE" 2>/dev/null &
    HTTPS_PID=$!
    t_track "$HTTPS_PID"
    __n=0
    while [ "$__n" -lt 1500 ]; do
        if [ -s "$HTTPS_PORTFILE" ]; then
            HTTPS_PORT=$(head -1 "$HTTPS_PORTFILE")
            return 0
        fi
        sleep 0.02
        __n=$((__n + 1))
    done
    return 1
}

servers_stop() {
    [ -z "${HTTPS_PID:-}" ] || { kill "$HTTPS_PID" 2>/dev/null; wait "$HTTPS_PID" 2>/dev/null; HTTPS_PID=; }
    [ -z "${NET_PID:-}" ] || { kill "$NET_PID" 2>/dev/null; wait "$NET_PID" 2>/dev/null; NET_PID=; }
    [ -z "${HTTP_PID:-}" ] || { kill "$HTTP_PID" 2>/dev/null; wait "$HTTP_PID" 2>/dev/null; HTTP_PID=; }
    return 0
}
