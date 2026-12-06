# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.capitalize
# import: shlibs.compat

test_first_letter() { assert_out "Hello world" "str.capitalize 'hello world'"; }
test_rest_is_unchanged() { assert_out "HELLO" "str.capitalize HELLO"; assert_out "Hello" "str.capitalize Hello"; }
test_non_letters() { assert_out "1abc" "str.capitalize 1abc"; assert_out "" "str.capitalize ''"; assert_out "A" "str.capitalize a"; }
test_output_variable() { str.capitalize abc v; assert_eq Abc "$v"; }
test_works_under_shlibs_compat() { f() { str.capitalize abc r; echo "$r"; }; assert_out Abc 'shlibs.compat f'; }
test_bad_output_variable_name() { assert_rc 2 "str.capitalize a 'bad name'"; }

test_utf8_first_character() {
    LC_ALL=en_US.UTF-8
    str.capitalize 'éa' a; str.capitalize 'ñandú' b
    unset LC_ALL
    assert_eq "Éa Ñandú" "$a $b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=500 _n=500 ;;   # str.upper in shell code (str._case): about 70 us
        *) _budget=100 _n=500 ;;   # about 17 us
    esac
    assert_perf "$_budget" "$_n" "str.capitalize hello v"
}
