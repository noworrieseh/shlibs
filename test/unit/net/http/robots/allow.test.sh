# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.robots.allow
# import: data.array

rules() { data.array.isarray R || data.array.global R; data.array.clear R; data.array.append R "$@"; }

test_longest_match_wins() {
    rules 'D/private/' 'A/private/ok.html' 'D/'
    assert_rc 1 "net.http.robots.allow R /private/x"
    assert_rc 0 "net.http.robots.allow R /private/ok.html"
    assert_rc 1 "net.http.robots.allow R /index.html" "D/ matches everything"
    rules 'D/a' 'A/a'; assert_rc 0 "net.http.robots.allow R /a/b" "Allow wins a tie"
}
test_no_rules_allow() {
    data.array.global R
    data.array.clear R; assert_rc 0 "net.http.robots.allow R /anything"
    rules 'D/x/'; assert_rc 0 "net.http.robots.allow R /y/"
}
test_wildcards() {
    rules 'D/*.php$'
    assert_rc 1 "net.http.robots.allow R /a/b.php"
    assert_rc 0 "net.http.robots.allow R '/a/b.php?x=1'"
    rules 'D/fish*.html'
    assert_rc 1 "net.http.robots.allow R /fish/salmon.html"
    assert_rc 0 "net.http.robots.allow R /Fish.html" "case matters"
    rules 'D/x$'; assert_rc 1 "net.http.robots.allow R /x"; assert_rc 0 "net.http.robots.allow R /xy"
    rules 'D/a?b[c]'; assert_rc 1 "net.http.robots.allow R '/a?b[c]d'"; assert_rc 0 "net.http.robots.allow R '/aXb[c]'" "? and [ ] are not patterns"
    rules 'D/*/q*z$'; assert_rc 1 "net.http.robots.allow R /p/qaz"; assert_rc 0 "net.http.robots.allow R /p/qaza"
}
test_bad_arguments() { assert_rc 2 "net.http.robots.allow 'bad name' /"; assert_rc 2 "net.http.robots.allow R"; }

# the rules are walked with a data.array cursor: a name that is not an array is refused (it used to be
# read as no rules, so everything was allowed), and no cursor is left behind
test_a_name_that_is_not_an_array_is_status_2() { assert_rc 2 "net.http.robots.allow NOSUCH /"; }
test_leaves_no_cursor_behind() {
    rules 'D/a' 'A/a/b'
    net.http.robots.allow R /a/b
    assert_no_vars __net_http_robots_allow_c
}

# ---- performance ------------------------------------------------------------

test_perf() {
    rules 'D/private/' 'A/private/ok.html' 'D/*.php$' 'D/tmp' 'A/tmp/pub'
    assert_perf 2500 200 'net.http.robots.allow R /private/ok.html'   # five rules: about 0.35 ms
}