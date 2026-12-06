# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.rematch
# import: data.array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_match_and_groups() { data.array.global M; str.rematch 'key=value' '([a-z]+)=([a-z]+)' M; assert_eq 0 $?; assert_eq "key=value|key|value|" "$(contents M)"; }
test_leftmost_match_inside_the_text() { data.array.global M; str.rematch 'ab12cd34' '[0-9]+' M; assert_eq "12|" "$(contents M)"; }
test_no_groups() { data.array.global M; str.rematch abc b M; assert_eq "b|" "$(contents M)"; }
test_a_group_that_did_not_take_part_is_empty() { data.array.global M; str.rematch abc '(x)?(b)' M; assert_eq "b||b|" "$(contents M)"; }
test_no_match_leaves_the_array_alone() { data.array.declare M keep; str.rematch abc 'x(y)' M; assert_eq 1 $?; assert_eq "keep|" "$(contents M)"; }
test_literal_parentheses_do_not_count_as_groups() { data.array.global M; str.rematch 'f(x)' 'f\((x)\)' M; assert_eq "f(x)|x|" "$(contents M)"; }
test_bad_regex() { assert_rc 2 "str.rematch abc 'a(' M"; assert_rc 2 "str.rematch abc 'a(' M"; }
test_bad_arguments() { assert_rc 2 "str.rematch abc b"; assert_rc 2 "str.rematch abc b 'bad name'"; }
test_works_under_shlibs_compat() { data.array.global M; f() { str.rematch 'a=1' '(.)=(.)' M; data.array.get M 2 r; echo "$r"; }; assert_out 1 'shlibs.compat f'; }

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global M
    case $TEST_SHELL in
        sh) _budget=25000 _n=20 ;;   # portable default runs sed: about 3.3 ms
        *) _budget=500 _n=200 ;;   # about 65 us
    esac
    assert_perf "$_budget" "$_n" "str.rematch key=value '([a-z]+)=([a-z]+)' M"
}
