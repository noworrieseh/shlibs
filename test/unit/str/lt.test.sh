# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.lt

test_byte_order() {
    assert_ok "str.lt a b"
    assert_fails "str.lt b a"
    assert_fails "str.lt a a"
    assert_ok "str.lt B a" "upper case before lower case"
    assert_ok "str.lt 10 9" "strings, not numbers"
    assert_ok "str.lt '' a"
    assert_ok "str.lt ab abc"
}
test_strings_that_look_like_operators() { assert_ok "str.lt '(' ')'"; assert_ok "str.lt -n -z"; assert_fails "str.lt = ="; }
test_the_locale_does_not_matter() { LC_ALL=en_US.UTF-8; assert_ok "str.lt B a"; unset LC_ALL; }
test_wrong_number_of_arguments() { assert_rc 2 "str.lt a"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=10000 _n=20 ;;   # expr: one process, about 2 ms
        *) _budget=50 _n=500 ;;   # about 12 us
    esac
    assert_perf "$_budget" "$_n" "str.lt apple banana"
}
