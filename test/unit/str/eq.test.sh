# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.eq

test_equal() { assert_ok "str.eq abc abc"; }
test_different() { assert_fails "str.eq abc abd"; }
test_prefix_is_not_equal() { assert_fails "str.eq abc ab"; }
test_case_matters() { assert_fails "str.eq abc ABC"; }
test_empty_strings() {
    assert_ok "str.eq '' ''"
    assert_fails "str.eq '' a"
    assert_fails "str.eq a ''"
}
test_glob_characters_are_literal() {
    assert_fails "str.eq abc 'a*'"
    assert_fails "str.eq 'a*' abc"
    assert_ok "str.eq 'a*' 'a*'"
    assert_fails "str.eq b '[abc]'"
    assert_ok "str.eq '[abc]' '[abc]'"
    assert_fails "str.eq ab 'a?'"
}
test_operator_lookalikes() {
    assert_ok "str.eq -n -n"
    assert_fails "str.eq -n -z"
    assert_ok "str.eq '!' '!'"
    assert_ok "str.eq '(' '('"
    assert_fails "str.eq '(' ')'"
    assert_ok "str.eq = ="
    assert_ok "str.eq -o -o"
}
test_white_space_and_newlines() {
    assert_ok "str.eq 'a b' 'a b'"
    assert_fails "str.eq 'a b' 'a  b'"
    assert_fails "str.eq a 'a '"
    assert_ok "str.eq \"\$(printf 'x\\ny')\" \"\$(printf 'x\\ny')\""
}
test_wrong_number_of_arguments() {
    assert_rc 2 "str.eq a"
    assert_rc 2 "str.eq"
    assert_rc 2 "str.eq a a a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 "str.eq 'some string' 'some string'"
}
