# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.urldecode

test_decodes_percent_escapes() { assert_out "a b&c=d" "str.urldecode 'a%20b%26c%3Dd'"; }
test_plus_is_a_space() { assert_out "a b" "str.urldecode 'a+b'"; }
test_plain_text_unchanged() { assert_out "abc" "str.urldecode abc"; }

test_utf8_bytes() { assert_out "é" "str.urldecode %C3%A9"; }
test_a_percent_that_is_not_an_escape_is_kept() { assert_out "100% sure %zz" "str.urldecode '100%+sure+%zz'"; }
test_encoded_percent_and_letters() { assert_out "%A" "str.urldecode %25%41"; }

test_nul_is_left_encoded() { assert_out "a%00b" "str.urldecode a%00b"; }
test_literal_percent_and_backslash_survive_printf() {
    assert_out '50%\n %s \' "str.urldecode '50%\\n+%s+%5C'"
}
test_lower_case_hex() { assert_out "?" "str.urldecode %3f"; }
test_output_variable() { str.urldecode 'a%20b' v; assert_eq 'a b' "$v"; }
test_output_variable_keeps_a_trailing_newline() { str.urldecode 'a%0A' v; assert_eq "a
" "$v"; }
test_bad_output_variable_name() { assert_rc 2 "str.urldecode a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=2500 ;;   # the shell-code shlibs.printf: about 350 us
        *) _budget=1000 ;;    # about 170 us
    esac
    assert_perf "$_budget" 200 "str.urldecode 'a%20b%26c%3Dd' v"
}
