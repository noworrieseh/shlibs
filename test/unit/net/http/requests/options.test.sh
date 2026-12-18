# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
. "$TEST_ROOT/test/support/requests.sh"

setup() { net_have_python && rq_server; }
teardown() { net.http.requests.close S 2>/dev/null; rq_stop; }

test_method() {
    rq_need && return 0
    rq_o data 'k=v'; net.http.requests.options "$(rq_u /echo)" O r; assert_eq 0 $?
    net.http.requests.text r v
    assert_contains "$v" 'method=OPTIONS'
    assert_contains "$v" 'body=k=v'
}
test_bad_arguments() { assert_rc 2 'net.http.requests.options'; assert_rc 2 'net.http.requests.options http://x/'; }

test_perf() {
    rq_need && return 0
    net.http.requests.session S
    case $TEST_SHELL in dash|bash3) _budget=250000 ;; *) _budget=50000 ;; esac   # dash, bash 3.2: the portable map, perl's clock
    rq_o session S data k=v
    assert_perf "$_budget" 10 "net.http.requests.options $(rq_u /echo) O r"
}
