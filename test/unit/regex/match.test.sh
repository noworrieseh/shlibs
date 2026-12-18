# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: regex.match

test_match_and_text() {
    regex.match 'abc123def' '[0-9]+' m
    assert_eq 0 $?
    assert_eq 123 "$m"
}

test_no_match() {
    m=x
    regex.match 'abc' '[0-9]' m
    assert_eq 1 $?
    assert_eq '' "$m"
}

test_leftmost_longest() {
    regex.match 'xaaa yaaaa' 'a+' m
    assert_eq aaa "$m"
    regex.match 'abcd' '(ab|abcd)' m
    assert_eq abcd "$m"
}

test_anchors_and_classes() {
    assert_ok "regex.match 'foo bar' '^foo'"
    assert_fails "regex.match 'foo bar' '^bar'"
    assert_ok "regex.match 'foo bar' 'bar\$'"
    assert_ok "regex.match 'a1' '^[[:alpha:]][[:digit:]]\$'"
}

test_ignore_case() {
    regex.match -i 'Hello WORLD' 'world' m
    assert_eq 0 $?
    assert_eq WORLD "$m"
    assert_fails "regex.match 'Hello' 'hello'"
}

test_backslashes_are_regex_escapes() {
    assert_ok "regex.match 'a.b' 'a\\.b'"
    assert_fails "regex.match 'axb' 'a\\.b'"
}

test_bad_regex_and_arguments() {
    assert_rc 2 "regex.match abc '('"
    assert_rc 2 "regex.match abc"
    assert_rc 2 "regex.match abc a 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in dash) _b=25000; _n=20 ;; *) _b=500; _n=500 ;; esac
    assert_perf "$_b" "$_n" 'regex.match "the quick brown fox" "q[a-z]+k" m'
}
