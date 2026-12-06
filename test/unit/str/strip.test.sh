# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.strip

test_removes_first_occurrence_only() { assert_out "ab-c" "str.strip a-b-c -"; }
test_no_match_unchanged() { assert_out "abc" "str.strip abc -"; }

test_only_the_first_match_is_removed() { assert_out "ab-c" "str.strip 'a-b-c' '-'"; }
test_glob_pattern_removes_the_longest_match() { assert_out "abc" "str.strip 'abc123def' '[0-9]*'"; }
test_no_match_unchanged() { assert_out "abc" "str.strip abc z"; }

test_hash_and_percent_are_literal_in_the_pattern() {
    assert_out "x" "str.strip 'x#y' '#y'" "#y is not anchored at the start"
    assert_out "y" "str.strip 'y#y' '#y'"
    assert_out "ayy" "str.strip ayy %y" "%y is not anchored at the end"
    assert_out "ay" "str.strip 'a%yy' %y"
}
test_star_takes_the_whole_string() { assert_out "" "str.strip abc '*'"; }
test_empty_pattern_changes_nothing() { assert_out "abc" "str.strip abc ''"; }
test_output_variable() { str.strip a-b-c - v; assert_eq ab-c "$v"; }
test_bad_output_variable_name() { assert_rc 2 "str.strip a a 'bad name'"; }

test_utf8_question_mark_is_one_character() {
    LC_ALL=en_US.UTF-8
    str.strip 'aé€b' '?€' a
    unset LC_ALL
    assert_eq "ab" "$a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 45 us (str.replace)
    assert_perf 250 500 'str.strip a-b-c - v'
}
