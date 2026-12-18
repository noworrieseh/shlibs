# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.client.get
. "$TEST_ROOT/test/support/net.sh"

setup() { net_have_python && http_server; }
teardown() { servers_stop; }
need() { net_have_python && return 1; skip_on "$TEST_SHELL" "python3 is needed for the test server"; return 0; }

test_get_text() { need && return 0; net.http.client.get "http://127.0.0.1:$HTTP_PORT/redirect" v; assert_eq 0 $?; assert_eq 'final
' "$v"; }
test_prints() { need && return 0; run "net.http.client.get http://127.0.0.1:$HTTP_PORT/final"; assert_eq final "$OUTL"; }
test_http_errors_are_status_1() { need && return 0; net.http.client.get "http://127.0.0.1:$HTTP_PORT/status/404" v; assert_eq 1 $?; assert_eq 404 "$HTTP_STATUS"; assert_eq 'HTTP status 404' "$HTTP_ERROR"; }
test_bad_arguments() { assert_rc 2 "net.http.client.get"; assert_rc 2 "net.http.client.get http://x/ 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    need && return 0
    case $TEST_SHELL in
        dash|bash3) _budget=200000 ;;
        *) _budget=60000 ;;
    esac
    assert_perf "$_budget" 5 "net.http.client.get http://127.0.0.1:$HTTP_PORT/ v"
}