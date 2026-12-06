# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_repeats() { data.array.global Z; data.array.repeat Z 4 0; assert_eq "0|0|0|0|" "$(contents Z)"; }
test_zero_count_gives_an_empty_array() { data.array.global Z; data.array.repeat Z 0 x; data.array.length Z n; assert_eq 0 "$n"; }
test_replaces_an_existing_array() { data.array.declare Z a b c d e; data.array.repeat Z 2 x; assert_eq "x|x|" "$(contents Z)"; }
test_any_value() { data.array.global Z; data.array.global E; data.array.repeat Z 2 'a b*'; assert_eq "a b*|a b*|" "$(contents Z)"; data.array.repeat E 2 ''; data.array.length E n; assert_eq 2 "$n"; }
test_leading_zeros_are_decimal() { data.array.global Z; data.array.repeat Z 08 y; data.array.length Z n; assert_eq 8 "$n"; }
test_the_result_is_an_array_array() { data.array.global Z; data.array.repeat Z 2 q; data.array.append Z r; data.array.get Z 2 v; assert_eq r "$v"; }
test_bad_arguments() { assert_rc 2 "data.array.repeat 'bad name' 2 x"; assert_rc 2 "data.array.repeat Z -1 x"; assert_rc 2 "data.array.repeat Z x x"; assert_rc 2 "data.array.repeat Z '' x"; }
test_works_under_shlibs_compat() { data.array.global Z; f() { data.array.repeat Z 3 v; data.array.get Z 2 r; echo "$r"; }; assert_out v 'shlibs.compat f'; }

test_count_forms() {
    data.array.global rp_R
    data.array.repeat rp_R 03 x;  assert_eq "x|x|x|" "$(contents rp_R)" "03"
    data.array.repeat rp_R 00 x;  assert_eq "" "$(contents rp_R)" "00"
    assert_rc 2 'data.array.repeat rp_R 1234567890 x' "10 digits is refused"
    assert_rc 2 'data.array.repeat rp_R 99999999999999999999 x' "huge"
    assert_rc 2 'data.array.repeat rp_R +3 x' "a sign"
}
test_argument_count() { assert_rc 2 'data.array.repeat rp_R 2'; assert_rc 2 'data.array.repeat rp_R 2 x y'; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=1000 ;;   # one eval per element: about 320 us
        *) _budget=250 ;;     # about 90 us
    esac
    assert_perf "$_budget" 200 "data.array.repeat Z 16 0"
}

# only data.array.global and data.array.local make arrays
test_a_name_that_is_not_an_array_is_status_2() {
    assert_rc 2 'data.array.repeat rp_new 2 x' "unset"
    assert_rc 1 'data.array.isarray rp_new' "not created"
}
