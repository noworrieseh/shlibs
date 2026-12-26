# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
# import: data.map
. "$TEST_ROOT/test/support/requests.sh"

setup() { net_have_python && rq_server; }
teardown() { rq_stop; }
echo TEST1
test_close_ends_the_connections() {
    rq_need && return 0
    net.http.requests.session S
    rq_o session S; net.http.requests.get "$(rq_u /conns)" O r
    net.http.requests.close S; assert_eq 0 $?
    assert_fails 'data.map.ismap S'
    assert_fails 'data.map.ismap S__ck'
    net.http.requests.text r v; assert_eq '1
' "$v" "the response stays readable"
    net.http.requests.session S
    rq_o session S; net.http.requests.get "$(rq_u /conns)" O r; net.http.requests.text r v; assert_eq '2
' "$v"
    net.http.requests.close S
}
test_not_a_session() {
    assert_rc 2 'net.http.requests.close'
    assert_rc 2 'net.http.requests.close NOPE'
    data.map.global M
    assert_rc 2 'net.http.requests.close M'
}

test_perf() {
    case $TEST_SHELL in dash|bash3) _budget=10000 ;; *) _budget=5000 ;; esac     # dash, bash 3.2: the portable map
    assert_perf "$_budget" 20 'net.http.requests.session P; net.http.requests.close P'
}
