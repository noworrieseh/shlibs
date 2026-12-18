# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.cookie
# import: data.map

setup() {
    printf '%s\n' '# Netscape HTTP Cookie File' '' \
        '127.0.0.1	FALSE	/	FALSE	0	sid	abc' \
        '.example.com	TRUE	/	TRUE	0	sub	1' \
        '#HttpOnly_127.0.0.1	FALSE	/	FALSE	0	ho	yes' \
        '127.0.0.1	FALSE	/	FALSE	1	old	gone' >jar.txt
}
test_load() {
    data.map.global J
    net.http.cookie.load J jar.txt; assert_eq 0 $?
    net.http.cookie.get J sid v; assert_eq abc "$v"
    net.http.cookie.get J ho v; assert_eq yes "$v" "#HttpOnly_ lines are cookies"
    assert_rc 1 'net.http.cookie.get J old' "expired"
    net.http.cookie.header J www.example.com / https v; assert_eq sub=1 "$v" "TRUE: subdomains too"
}
test_missing() { data.map.global J; assert_rc 1 'net.http.cookie.load J nofile'; assert_rc 2 'net.http.cookie.load nomap jar.txt'; }

test_perf() {
    data.map.global J
    case $TEST_SHELL in dash|bash3) _budget=40000 ;; *) _budget=10000 ;; esac
    assert_perf "$_budget" 10 'net.http.cookie.load J jar.txt' 'four cookies'
}
