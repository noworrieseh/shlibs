# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.message.head

test_head() {
    net.http.message.head GET '/a?b=1' example.com:8080 'Accept: */*

X-A: 1' v; assert_eq 0 $?
    want=$(printf 'GET /a?b=1 HTTP/1.1\r\nHost: example.com:8080\r\nAccept: */*\r\nX-A: 1\r\n\r\nx'); want=${want%x}
    assert_eq "$want" "$v"
    net.http.message.head GET http://h/x '' '' v
    want=$(printf 'GET http://h/x HTTP/1.1\r\n\r\nx'); want=${want%x}
    assert_eq "$want" "$v" "no Host line for an empty HOST"
}
test_bad() {
    assert_rc 2 "net.http.message.head 'G T' / h '' v"
    assert_rc 2 "net.http.message.head GET '/a b' h '' v"
    cr=$(printf '\r'); assert_rc 2 "net.http.message.head GET / h 'X: 1$cr' v"
    assert_rc 2 "net.http.message.head GET / h ''"
}

test_perf() {
    case $TEST_SHELL in dash|bash3) _budget=2000 ;; *) _budget=400 ;; esac
    assert_perf "$_budget" 50 "net.http.message.head GET / h 'A: 1
B: 2' v"
}
