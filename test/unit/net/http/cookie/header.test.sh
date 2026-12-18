# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.cookie
# import: data.map

setup() {
    data.map.global J
    net.http.cookie.store J h.example.com / 'Set-Cookie: a=1; Path=/
Set-Cookie: p=2; Path=/only
Set-Cookie: s=3; Path=/; Secure
Set-Cookie: d=4; Domain=example.com; Path=/'
    net.http.cookie.set J any 5
}
test_matching() {
    net.http.cookie.header J h.example.com /x http v; assert_eq 0 $?
    for c in a=1 d=4 any=5; do assert_contains "$v" "$c"; done
    case $v in *p=2*|*s=3*) fail "path or Secure: $v" ;; esac
    net.http.cookie.header J h.example.com /only/x https v; assert_contains "$v" p=2; assert_contains "$v" s=3
    net.http.cookie.header J other.example.com / http v; assert_contains "$v" d=4
    case $v in *a=1*) fail "a host-only cookie went to another host" ;; esac
    net.http.cookie.header J h.example.com /onlyx http v; case $v in *p=2*) fail "/only is not a prefix of /onlyx" ;; esac
}
test_bad() { assert_rc 2 'net.http.cookie.header nomap h / http v'; assert_rc 2 "net.http.cookie.header J h / http 'bad name'"; }

test_perf() {
    case $TEST_SHELL in dash) _budget=60000 ;; bash3) _budget=25000 ;; *) _budget=8000 ;; esac
    assert_perf "$_budget" 10 'net.http.cookie.header J h.example.com /x http v' 'five cookies'
}
