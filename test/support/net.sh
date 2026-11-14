# (not a test) helpers for tests that need a local server; they use python3, and skip without it.
#
#   net_fixture MODE          start test/support/net_fixture.py MODE (one connection), port in NET_PORT;
#                             MODE: exchange, delayed_response, read_exact, stall, capture_request
#                             (the request is then in $NET_CAPTURE)
#   http_server               start test/support/http_server.py, port in HTTP_PORT
#   servers_stop              stop them (call it from teardown)

net_have_python() { command -v python3 >/dev/null 2>&1; }

net_fixture() {
    NET_PORTFILE=$TEST_DIR/net.port
    NET_CAPTURE=$TEST_DIR/net.capture
    rm -f "$NET_PORTFILE"
    python3 "$TEST_ROOT/test/support/net_fixture.py" "$1" "$NET_PORTFILE" "$NET_CAPTURE" >/dev/null 2>&1 &
    NET_PID=$!
    __n=0
    while [ "$__n" -lt 200 ]; do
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
    python3 -u "$TEST_ROOT/test/support/http_server.py" >"$HTTP_PORTFILE" 2>/dev/null &
    HTTP_PID=$!
    __n=0
    while [ "$__n" -lt 200 ]; do
        if [ -s "$HTTP_PORTFILE" ]; then
            HTTP_PORT=$(head -1 "$HTTP_PORTFILE")
            return 0
        fi
        sleep 0.02
        __n=$((__n + 1))
    done
    return 1
}

servers_stop() {
    [ -z "${NET_PID:-}" ] || { kill "$NET_PID" 2>/dev/null; wait "$NET_PID" 2>/dev/null; NET_PID=; }
    [ -z "${HTTP_PID:-}" ] || { kill "$HTTP_PID" 2>/dev/null; wait "$HTTP_PID" 2>/dev/null; HTTP_PID=; }
    return 0
}
