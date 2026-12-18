# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.cookie
# import: data.map

H='Set-Cookie: sid=abc; Path=/; HttpOnly
Set-Cookie: scoped=x; Path=/only
Set-Cookie: sec=yes; Secure
Set-Cookie: dom=1; Domain=example.com
Set-Cookie: bad=1; Domain=other.invalid
Set-Cookie: gone=1; Max-Age=0
X-Other: 1
'
test_store() {
    data.map.global J
    net.http.cookie.store J www.example.com /a/b "$H"; assert_eq 0 $?
    net.http.cookie.get J sid v; assert_eq abc "$v"
    net.http.cookie.get J dom v; assert_eq 1 "$v"
    assert_rc 1 'net.http.cookie.get J bad' "a domain the host is not in is refused"
    assert_rc 1 'net.http.cookie.get J gone' "Max-Age=0"
    assert_rc 0 'data.map.has J "www.example.com;/a;sec"' "the default path: the request's directory"
    assert_rc 0 'data.map.has J "example.com;/a;dom"' "a domain cookie: the default path too"
}
test_expires_and_removal() {
    data.map.global J
    net.http.cookie.store J h / 'Set-Cookie: old=1; Expires=Sun, 06 Nov 1994 08:49:37 GMT'
    assert_rc 1 'net.http.cookie.get J old' "already expired"
    net.http.cookie.store J h / 'Set-Cookie: a=1; Path=/'
    net.http.cookie.store J h / 'Set-Cookie: a=; Path=/; Max-Age=0'
    assert_rc 1 'net.http.cookie.get J a' "removed"
}
test_bad() { assert_rc 2 'net.http.cookie.store nomap h / x'; }

test_perf() {
    data.map.global J
    case $TEST_SHELL in dash) _budget=60000 ;; bash3) _budget=25000 ;; *) _budget=8000 ;; esac
    assert_perf "$_budget" 10 "net.http.cookie.store J h / 'Set-Cookie: a=1; Path=/'" 'one cookie'
}
