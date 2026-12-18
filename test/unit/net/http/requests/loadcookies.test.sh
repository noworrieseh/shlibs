# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
# import: data.map
. "$TEST_ROOT/test/support/requests.sh"

setup() {
    net_have_python && rq_server
    printf '%s\n' '# Netscape HTTP Cookie File' '' \
        '127.0.0.1	FALSE	/	FALSE	0	sid	abc' \
        '.example.com	TRUE	/	TRUE	0	sub	1' \
        '#HttpOnly_127.0.0.1	FALSE	/	FALSE	0	ho	yes' \
        '127.0.0.1	FALSE	/	FALSE	1	old	gone' \
        '127.0.0.1	FALSE	/only	FALSE	4102444800	scoped	x' >jar.txt
}
teardown() { net.http.requests.close S 2>/dev/null; rq_stop; }
body() { net.http.requests.text r v; v=${v%"$RQ_NL"}; }

test_load() {
    net.http.requests.session S
    net.http.requests.loadcookies S jar.txt; assert_eq 0 $?
    net.http.requests.cookie S sid v; assert_eq abc "$v"
    net.http.requests.cookie S ho v; assert_eq yes "$v" "#HttpOnly_ lines are cookies"
    net.http.requests.cookie S sub v; assert_eq 1 "$v"
    assert_rc 1 'net.http.requests.cookie S old' "an expired cookie is left out"
}
test_sent_where_they_match() {
    rq_need && return 0
    net.http.requests.session S -b jar.txt          # session -b FILE loads it too
    rq_o session S; net.http.requests.get "$(rq_u /echo)" O r; body
    assert_contains "$v" 'sid=abc'; assert_contains "$v" 'ho=yes'
    case $v in *sub=*|*scoped=*) fail "a cookie for another domain or path was sent: $v" ;; esac
    rq_o session S; net.http.requests.get "$(rq_u /only/echo)" O r; body; assert_contains "$v" 'scoped=x'
}
test_missing_file() {
    net.http.requests.session S
    assert_rc 1 'net.http.requests.loadcookies S nofile'
}
test_bad_arguments() {
    assert_rc 2 'net.http.requests.loadcookies'
    assert_rc 2 'net.http.requests.loadcookies S'
    assert_rc 2 'net.http.requests.loadcookies nothing jar.txt'
}

test_perf() {
    net.http.requests.session S
    case $TEST_SHELL in dash|bash3) _budget=60000 ;; *) _budget=20000 ;; esac
    assert_perf "$_budget" 20 'net.http.requests.loadcookies S jar.txt' 'a five-cookie file'
}
