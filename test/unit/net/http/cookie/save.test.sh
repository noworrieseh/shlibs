# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.cookie
# import: data.map

test_round_trip() {
    data.map.global J; data.map.global K
    net.http.cookie.store J h.example.com / 'Set-Cookie: a=1; Path=/
Set-Cookie: s=2; Path=/x; Secure
Set-Cookie: d=3; Domain=example.com'
    net.http.cookie.set J any 9
    net.http.cookie.save J out; assert_eq 0 $?
    assert_contains "$(cat out)" '# Netscape HTTP Cookie File'
    assert_contains "$(cat out)" 'h.example.com	FALSE	/	FALSE	0	a	1'
    assert_contains "$(cat out)" 'h.example.com	FALSE	/x	TRUE	0	s	2'
    assert_contains "$(cat out)" '.example.com	TRUE	/	FALSE	0	d	3' "a leading dot for subdomains"
    case $(cat out) in *any*) fail "a cookie with no domain is not written" ;; esac
    net.http.cookie.load K out
    net.http.cookie.get K s v; assert_eq 2 "$v"
}
test_cannot_write() { data.map.global J; assert_rc 1 'net.http.cookie.save J /nonexistent/dir/x'; assert_rc 2 'net.http.cookie.save nomap x'; }

test_perf() {
    data.map.global J; net.http.cookie.store J h / 'Set-Cookie: a=1; Path=/
Set-Cookie: b=2; Path=/'
    case $TEST_SHELL in dash|bash3) _budget=40000 ;; *) _budget=10000 ;; esac
    assert_perf "$_budget" 10 'net.http.cookie.save J out' 'two cookies'
}
