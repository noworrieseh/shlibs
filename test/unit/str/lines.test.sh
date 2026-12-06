# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.lines
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_lines() { data.array.local L; str.lines "a
b
c" L; assert_eq "a|b|c|" "$(contents L)"; }
test_a_trailing_newline_ends_the_last_line() { data.array.local L; str.lines "a
b
" L; assert_eq "a|b|" "$(contents L)"; }
test_empty_lines_are_kept() { data.array.local L; str.lines "a

b

" L; assert_eq "a||b||" "$(contents L)"; }
test_empty_string_has_no_lines() { data.array.declare L x; str.lines "" L; data.array.length L n; assert_eq 0 "$n"; }
test_one_newline_is_one_empty_line() { data.array.local L; str.lines "
" L; data.array.length L n; assert_eq 1 "$n"; }
test_lines_keep_their_white_space() { data.array.local L; str.lines "  a 
* ?" L; assert_eq "  a |* ?|" "$(contents L)"; }
test_bad_arguments() { assert_rc 2 "str.lines a"; assert_rc 2 "str.lines a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global L
    T="one
two
three"
    assert_perf 500 200 'str.lines "$T" L'
}
