# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.header.get

H='Content-Type: text/plain
X-A: one
x-a:  two  
Set-Cookie: a=1, b
Set-Cookie: c=2
'
test_any_case_joined() {
    net.http.header.get "$H" content-type v; assert_eq 0 $?; assert_eq text/plain "$v"
    net.http.header.get "$H" X-a v; assert_eq 'one, two' "$v"
    net.http.header.get -f "$H" x-A v; assert_eq one "$v" "-f: the first"
    net.http.header.get "$H" set-cookie v; assert_eq 'a=1, b
c=2' "$v" "Set-Cookie lines with a newline"
}
test_carriage_returns_dropped() {
    cr=$(printf '\r')
    net.http.header.get "Location: /x$cr" location v; assert_eq /x "$v"
}
test_missing_and_printed() {
    v=stale; net.http.header.get "$H" nope v; assert_eq 1 $?; assert_eq '' "$v"
    assert_out text/plain "net.http.header.get \"\$H\" content-type"
}
test_bad() { assert_rc 2 'net.http.header.get x'; assert_rc 2 "net.http.header.get x y 'bad name'"; }

test_perf() {
    case $TEST_SHELL in dash|bash3) _budget=4000 ;; *) _budget=800 ;; esac
    assert_perf "$_budget" 50 "net.http.header.get \"\$H\" x-a v" 'five lines'
}
