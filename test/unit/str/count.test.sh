# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.count

test_count() { assert_out 3 "str.count a-b-c-d -"; assert_out 0 "str.count abc z"; assert_out 2 "str.count abab ab"; }
test_non_overlapping() { assert_out 2 "str.count aaaa aa"; assert_out 1 "str.count aaa aa"; }
test_empty_sub_counts_the_gaps() { assert_out 4 "str.count abc ''"; assert_out 1 "str.count '' ''"; }
test_sub_is_literal() { assert_out 1 "str.count 'a*b' '*'"; assert_out 0 "str.count abc '?'"; }
test_glob_and_special_characters_are_literal() {
    assert_out 2 "str.count 'a[b]c[b]' '[b]'"; assert_out 2 "str.count '#a#' '#'"; assert_out 2 "str.count 'a\\b\\c' '\\'"
    assert_out 3 "str.count 'x...y...z...' '...'"
}
test_spaces_and_newlines() { str.count ' a  b ' ' ' v; assert_eq 4 "$v"; str.count 'a
b
' '
' v; assert_eq 2 "$v"; }
test_output_variable() { str.count a,b,c , v; assert_eq 2 "$v"; }
test_bad_arguments() { assert_rc 2 "str.count a"; assert_rc 2 "str.count a a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 30 us
    assert_perf 250 500 "str.count a-b-c-d - v"
}
