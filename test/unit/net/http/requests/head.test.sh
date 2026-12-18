# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
# import: data.map
. "$TEST_ROOT/test/support/requests.sh"

setup() { net_have_python && rq_server; }
teardown() { net.http.requests.close S 2>/dev/null; rq_stop; }

test_no_body_and_no_redirects() {
    rq_need && return 0
    net.http.requests.head "$(rq_u /)" '' r; assert_eq 0 $?
    data.map.get r status_code v; assert_eq 200 "$v"
    data.map.get r size v; assert_eq 0 "$v"
    net.http.requests.header r Content-Length v; assert_eq 26 "$v"
    net.http.requests.head "$(rq_u /redirect)" '' r; data.map.get r status_code v; assert_eq 302 "$v"
    rq_o allow_redirects true; net.http.requests.head "$(rq_u /redirect)" O r; data.map.get r status_code v; assert_eq 200 "$v"
}
test_keeps_the_connection() {
    rq_need && return 0
    net.http.requests.session S
    rq_o session S; net.http.requests.head "$(rq_u /chunked)" O r
    rq_o session S; net.http.requests.get "$(rq_u /conns)" O r; net.http.requests.text r v; assert_eq "1$RQ_NL" "$v"
}
test_bad_arguments() { assert_rc 2 'net.http.requests.head'; }

test_perf() {
    rq_need && return 0
    net.http.requests.session S
    case $TEST_SHELL in dash|bash3) _budget=250000 ;; *) _budget=50000 ;; esac   # dash, bash 3.2: the portable map, perl's clock
    rq_o session S
    assert_perf "$_budget" 10 "net.http.requests.head $(rq_u /) O r"
}
