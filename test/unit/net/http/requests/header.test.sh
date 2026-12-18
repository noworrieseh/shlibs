# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
# import: data.map
. "$TEST_ROOT/test/unit/net/http/requests/_canned.sh"
H='Content-Type: text/plain
X-Many: a
x-many:  b 
Set-Cookie: a=1, more
Set-Cookie: b=2
'
test_any_case() {
    canned 200 OK "$H"
    net.http.requests.header r content-type v; assert_eq 0 $?; assert_eq text/plain "$v"
    net.http.requests.header r CONTENT-TYPE v; assert_eq text/plain "$v"
    assert_out text/plain 'net.http.requests.header r Content-Type'
}
test_several_are_joined() {
    canned 200 OK "$H"
    net.http.requests.header r X-Many v; assert_eq 'a, b' "$v"
    net.http.requests.header r set-cookie v; assert_eq 'a=1, more
b=2' "$v"
}
test_missing() {
    canned 200 OK "$H"
    v=stale; net.http.requests.header r Nope v; assert_eq 1 $?; assert_empty "$v"
}
test_bad_arguments() {
    assert_rc 2 'net.http.requests.header r'
    assert_rc 2 'net.http.requests.header nothing X'
    canned 200 OK "$H"
    assert_rc 2 "net.http.requests.header r X 'bad name'"
}

test_perf() {
    canned 200 OK "$H"
    case $TEST_SHELL in dash|bash3) _budget=5000 ;; *) _budget=2500 ;; esac      # dash, bash 3.2: the portable map
    assert_perf "$_budget" 100 'net.http.requests.header r x-many v'
}
