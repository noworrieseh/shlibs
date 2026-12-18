# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.truncate

test_cuts_with_a_suffix() { assert_out "abc..." "str.truncate abcdefgh 6 ..."; }
test_cuts_without_a_suffix() { assert_out "abcd" "str.truncate abcdefgh 4 ''"; }
test_short_strings_are_unchanged() { assert_out "abc" "str.truncate abc 6 ..."; assert_out "abcdef" "str.truncate abcdef 6 ..."; }
test_zero_width() { assert_out "" "str.truncate abc 0 ''"; }
test_output_variable() { str.truncate abcdefgh 5 '~' v; assert_eq 'abcd~' "$v"; }
test_bad_arguments() {
    assert_rc 2 "str.truncate abc 2"
    assert_rc 2 "str.truncate abcdef 2 ..." "suffix longer than width"
    assert_rc 2 "str.truncate abc -1 ''"
    assert_rc 2 "str.truncate abcdef 2 '' 'bad name'"
}

test_utf8_width_is_in_characters() {
    LC_ALL=en_US.UTF-8
    str.truncate 'héllo wörld €' 7 '…' a; str.truncate '日本語テキスト' 5 '…' b
    unset LC_ALL
    assert_eq "héllo …|日本語テ…" "$a|$b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=500 _n=500 ;;   # about 75 us
        *) _budget=250 _n=500 ;;   # about 40 us
    esac
    assert_perf "$_budget" "$_n" "str.truncate 'a long line of text' 10 ... v"
}
