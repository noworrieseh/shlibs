# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_creates_with_values() {
    data.array.global G a 'b c' ''
    data.array.length G R; assert_eq 3 "$R"
    data.array.get G 1 R; assert_eq 'b c' "$R"
    assert_ok 'data.array.isarray G'
}

test_outlives_the_function() {
    _f() { data.array.global FG x y; }
    _f
    data.array.join FG , R
    assert_eq x,y "$R"
}

test_taken_name_is_status_1() {
    data.array.global G a
    assert_rc 1 'data.array.global G b'
    data.array.get G 0 R; assert_eq a "$R" "the array is untouched"
    S=scalar
    assert_rc 1 'data.array.global S'
    assert_eq scalar "$S"
}

test_declare_is_the_same_function() {
    data.array.declare D 1 2
    assert_ok 'data.array.isarray D'
    assert_rc 1 'data.array.global D'
}

test_bad_name_is_status_2() {
    assert_rc 2 'data.array.global 1bad'
    assert_rc 2 'data.array.global ""'
}

test_perf() {
    case $TEST_SHELL in
        dash) _budget=500 ;;
        *) _budget=250 ;;
    esac
    assert_perf "$_budget" 200 'data.array.global PG 1 2 3; data.array.undeclare PG' 'global + undeclare'
}

test_argument_count() {
    data.array.global ac_A
    data.array.fill ac_A a b
    assert_rc 2 'data.array.global' "too few"
    assert_eq "a|b|" "$(contents ac_A)" "unchanged"
}
