# import: net.http.robotsallow
# import: data.array

rules() { data.array.isarray R || data.array.global R; data.array.clear R; data.array.push R "$@"; }

test_longest_match_wins() {
    rules 'D/private/' 'A/private/ok.html' 'D/'
    assert_rc 1 "net.http.robotsallow R /private/x"
    assert_rc 0 "net.http.robotsallow R /private/ok.html"
    assert_rc 1 "net.http.robotsallow R /index.html" "D/ matches everything"
    rules 'D/a' 'A/a'; assert_rc 0 "net.http.robotsallow R /a/b" "Allow wins a tie"
}
test_no_rules_allow() {
    data.array.global R
    data.array.clear R; assert_rc 0 "net.http.robotsallow R /anything"
    rules 'D/x/'; assert_rc 0 "net.http.robotsallow R /y/"
}
test_wildcards() {
    rules 'D/*.php$'
    assert_rc 1 "net.http.robotsallow R /a/b.php"
    assert_rc 0 "net.http.robotsallow R '/a/b.php?x=1'"
    rules 'D/fish*.html'
    assert_rc 1 "net.http.robotsallow R /fish/salmon.html"
    assert_rc 0 "net.http.robotsallow R /Fish.html" "case matters"
    rules 'D/x$'; assert_rc 1 "net.http.robotsallow R /x"; assert_rc 0 "net.http.robotsallow R /xy"
    rules 'D/a?b[c]'; assert_rc 1 "net.http.robotsallow R '/a?b[c]d'"; assert_rc 0 "net.http.robotsallow R '/aXb[c]'" "? and [ ] are not patterns"
    rules 'D/*/q*z$'; assert_rc 1 "net.http.robotsallow R /p/qaz"; assert_rc 0 "net.http.robotsallow R /p/qaza"
}
test_bad_arguments() { assert_rc 2 "net.http.robotsallow 'bad name' /"; assert_rc 2 "net.http.robotsallow R"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    rules 'D/private/' 'A/private/ok.html' 'D/*.php$' 'D/tmp' 'A/tmp/pub'
    assert_perf 2500 200 'net.http.robotsallow R /private/ok.html'   # five rules: about 0.35 ms
}