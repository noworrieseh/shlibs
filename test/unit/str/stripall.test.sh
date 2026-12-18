# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.stripall

test_removes_every_occurrence() { assert_out "abc" "str.stripall a-b-c -"; }
test_no_match_unchanged() { assert_out "abc" "str.stripall abc -"; }

test_every_match_is_removed() { assert_out "abc" "str.stripall 'a-b-c' '-'"; }
test_glob_pattern() { assert_out "abc" "str.stripall 'a1b22c333' '[0-9]'"; }
test_no_match_unchanged() { assert_out "abc" "str.stripall abc z"; }

test_hash_and_percent_are_literal_in_the_pattern() {
    assert_out "ac" "str.stripall 'a#bc#b' '#b'"
    assert_out "a" "str.stripall 'a%b%c' '%?'"
}
test_longest_match_at_each_position() { assert_out "a" "str.stripall 'axxxbxx' 'x*x'" "x*x runs from the first x to the last"; assert_out "ab" "str.stripall 'a12b3' '[0-9]'"; }
test_star_removes_everything() { assert_out "" "str.stripall abc '*'"; }
test_output_variable() { str.stripall a-b-c - v; assert_eq abc "$v"; }
test_bad_output_variable_name() { assert_rc 2 "str.stripall a a 'bad name'"; }

test_utf8_question_mark_is_one_character() {
    LC_ALL=en_US.UTF-8
    str.stripall 'é1ü2€3' '?[0-9]' a; str.stripall 'éaüa' '?a' b; str.stripall 'xéyéz' 'é' c
    unset LC_ALL
    assert_eq "[] [] [xyz]" "[$a] [$b] [$c]"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=500 _n=500 ;;   # portable default (str.replaceall): about 75 us
        *) _budget=100 _n=500 ;;   # about 16 us
    esac
    assert_perf "$_budget" "$_n" 'str.stripall a-b-c - v'
}
