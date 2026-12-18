# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
# import: data.map
. "$TEST_ROOT/test/support/requests.sh"

setup() { net_have_python && rq_server; }
teardown() { net.http.requests.close S 2>/dev/null; net.http.requests.close T 2>/dev/null; rq_stop; }

test_round_trip() {
    rq_need && return 0
    net.http.requests.session S -b 'pre=1'
    rq_o session S; net.http.requests.get "$(rq_u /cookie/set)" O r
    net.http.requests.savecookies S jar; assert_eq 0 $?
    assert_contains "$(cat jar)" '# Netscape HTTP Cookie File'
    assert_contains "$(cat jar)" '127.0.0.1	FALSE	/	FALSE	0	sid	abc'
    assert_contains "$(cat jar)" '127.0.0.1	FALSE	/	TRUE	0	sec	yes' "Secure"
    assert_contains "$(cat jar)" '127.0.0.1	FALSE	/only	FALSE	0	scoped	x'
    case $(cat jar) in *pre*) fail "a cookie for every host has no domain to write" ;; esac
    net.http.requests.session T
    net.http.requests.loadcookies T jar
    net.http.requests.cookie T sid v; assert_eq abc "$v"
}
test_domain_cookies_get_a_dot() {
    net.http.requests.session S
    printf '.example.com	TRUE	/	FALSE	0	d	1\n' >in
    net.http.requests.loadcookies S in
    net.http.requests.savecookies S out
    assert_contains "$(cat out)" '.example.com	TRUE	/	FALSE	0	d	1'
}
# session -j FILE: loaded at once, saved after every response that sets a cookie
test_jar_option() {
    rq_need && return 0
    net.http.requests.session S -j jar
    rq_o session S; net.http.requests.get "$(rq_u /cookie/set)" O r
    assert_contains "$(cat jar)" "	sid	abc" "saved after the response"
    rq_o session S; net.http.requests.get "$(rq_u /cookie/clear)" O r
    case $(cat jar) in *"	sid	"*) fail "sid was removed" ;; esac
    net.http.requests.session T -j jar
    net.http.requests.cookie T scoped v; assert_eq x "$v" "a new session loads it"
}
test_cannot_write() {
    net.http.requests.session S
    assert_rc 1 'net.http.requests.savecookies S /nonexistent/dir/jar'
    assert_rc 2 'net.http.requests.savecookies S'
    assert_rc 2 'net.http.requests.savecookies nothing jar'
}

test_perf() {
    net.http.requests.session S -b 'a=1'
    printf '127.0.0.1	FALSE	/	FALSE	0	a	1\n127.0.0.1	FALSE	/	FALSE	0	b	2\n' >in
    net.http.requests.loadcookies S in
    case $TEST_SHELL in dash|bash3) _budget=60000 ;; *) _budget=20000 ;; esac
    assert_perf "$_budget" 20 'net.http.requests.savecookies S out' 'two cookies'
}
