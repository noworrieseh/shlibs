# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.regex
# import: shell.compat

test_prints_the_first_group() { assert_out "123" "str.regex abc123 '([0-9]+)'"; }
test_no_match_fails() { assert_rc 1 "str.regex abc '([0-9]+)'"; }
test_group_inside_text() { assert_out "world" "str.regex 'hello world!' 'hello ([a-z]+)'"; }

test_output_variable() {
    str.regex abc123 '([0-9]+)' r
    assert_eq 123 "$r"
}

test_output_variable_is_emptied_when_there_is_no_match() {
    r=keep
    assert_rc 1 "str.regex abc '([0-9]+)' r"
    assert_eq '' "$r" "status 1 leaves no stale value (GUIDE.md section 5)"
}

test_match_without_a_group_gives_an_empty_value() {
    r=STALE
    str.regex abc 'b' r
    assert_eq "" "$r"
}

test_bad_output_variable_name_is_rejected() {
    assert_rc 2 "str.regex abc '(b)' 'bad name'"
}

test_works_under_shell_compat() {
    f() { str.regex "key=value" '=(.*)' r; echo "$r"; }
    assert_out value 'shell.compat f'
}

test_bad_regex_is_status_2() {
    assert_rc 2 "str.regex abc 'a('"
    assert_rc 2 "str.regex abc 'a(' r"
    assert_rc 2 "str.regex abc 'a('" "the second call is answered from the cache"
}
test_a_good_regex_that_does_not_match_is_status_1_twice() {
    assert_rc 1 "str.regex abc 'x(y)'"
    assert_rc 1 "str.regex abc 'x(y)'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=25000 _n=20 ;;   # portable default runs a process: about 2.8 ms on macOS
        *) _budget=100 _n=500 ;;
    esac
    assert_perf "$_budget" "$_n" "str.regex abc123 '([0-9]+)' v"
}
