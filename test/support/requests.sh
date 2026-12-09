# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# (not a test) helpers for the lib/net/http/requests tests; they use python3 (and an external TLS client for https), and
# the tests skip without them.
#
#   rq_server             start test/support/requests_server.py (keep-alive), port in RQ_PORT
#   rq_https_server       the same over TLS 1.3 (skipped where python3 has no TLS 1.3) with the test CA's leaf
#                         (make_certs: ca.pem), port in RQ_TLS_PORT
#   rq_connect_proxy      a one-CONNECT proxy for HTTPS, port in RQ_PROXY_PORT
#   rq_stop               stop them (call it from teardown)
#   rq_need               status 0 (and the test is skipped) when python3 is missing: `rq_need && return 0`
#   RQ_NL                 a newline
#   rq_u PATH             http://127.0.0.1:RQ_PORT/PATH;   rq_s PATH  https://localhost:RQ_TLS_PORT/PATH
. "$TEST_ROOT/test/support/net.sh"
PYTHONDONTWRITEBYTECODE=1; export PYTHONDONTWRITEBYTECODE   # no __pycache__ in test/support
. "$TEST_ROOT/test/support/certs.sh"
RQ_NL='
'

__rq_start() { # PORTFILE PIDVAR PORTVAR ARGS...
    __rq_pf=$1 __rq_pv=$2 __rq_portv=$3
    shift 3
    rm -f "$__rq_pf"
    python3 -u "$TEST_ROOT/test/support/requests_server.py" "$@" >"$__rq_pf" 2>/dev/null &
    eval "$__rq_pv=\$!"
    t_track "$!"
    __rq_n=0
    while [ "$__rq_n" -lt 1500 ]; do
        if [ -s "$__rq_pf" ]; then
            eval "$__rq_portv=\$(head -1 \"\$__rq_pf\")"
            return 0
        fi
        sleep 0.02
        __rq_n=$((__rq_n + 1))
    done
    return 1
}
# TMPDIR is the test's directory, so this library's temporary directory goes with it (in zsh a test's
# subshell ends without running the zshexit hook that fs.file.cleanup uses)
rq_server() { TMPDIR=$TEST_DIR; export TMPDIR; __rq_start "$TEST_DIR/rq.port" RQ_PID RQ_PORT; }
rq_https_server() {
    if ! net_have_tls13; then
        skip_on "$TEST_SHELL" "python3's ssl has no TLS 1.3"
        return 1
    fi
    make_certs && __rq_start "$TEST_DIR/rqs.port" RQ_TLS_PID RQ_TLS_PORT --tls leaf.pem leaf.key
}
# rq_connect_proxy         start a one-CONNECT proxy, port in RQ_PROXY_PORT (for shell TLS through
#                         ext.tcp.forward); the HTTPS server must already be running
rq_connect_proxy() {
    rm -f "$TEST_DIR/rqp.port"
    python3 -u "$TEST_ROOT/test/support/net_fixture.py" connect_proxy "$TEST_DIR/rqp.port" >/dev/null 2>&1 &
    RQ_PROXY_PID=$!
    t_track "$!"
    __rq_n=0
    while [ "$__rq_n" -lt 1500 ]; do
        if [ -s "$TEST_DIR/rqp.port" ]; then
            RQ_PROXY_PORT=$(head -1 "$TEST_DIR/rqp.port")
            return 0
        fi
        sleep 0.02
        __rq_n=$((__rq_n + 1))
    done
    return 1
}
rq_stop() {
    [ -z "${RQ_PID:-}" ] || { kill "$RQ_PID" 2>/dev/null; wait "$RQ_PID" 2>/dev/null; RQ_PID=; }
    [ -z "${RQ_TLS_PID:-}" ] || { kill "$RQ_TLS_PID" 2>/dev/null; wait "$RQ_TLS_PID" 2>/dev/null; RQ_TLS_PID=; }
    [ -z "${RQ_PROXY_PID:-}" ] || { kill "$RQ_PROXY_PID" 2>/dev/null; wait "$RQ_PROXY_PID" 2>/dev/null; RQ_PROXY_PID=; }
    return 0
}
rq_need() { net_have_python && return 1; skip_on "$TEST_SHELL" "python3 is needed for the test server"; return 0; }
rq_u() { printf 'http://127.0.0.1:%s%s' "$RQ_PORT" "$1"; }
rq_s() { printf 'https://localhost:%s%s' "$RQ_TLS_PORT" "$1"; }

# rq_o KEY VALUE ...   the options map O for net.http.requests.request and the verbs, made afresh with these
# keys (lib/net/http/requests/request); headers given more than once are one "Name: value" line each
rq_o() {
    if data.map.ismap O 2>/dev/null; then data.map.clear O; else data.map.global O; fi
    while [ $# -ge 2 ]; do
        if [ "$1" = headers ] && data.map.has O headers; then
            data.map.get O headers __rq_o_v
            data.map.set O headers "$__rq_o_v
$2"
        else
            data.map.set O "$1" "$2"
        fi
        shift 2
    done
}
