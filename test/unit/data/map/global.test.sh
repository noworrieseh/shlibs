# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map
# import: data.array

test_creates_an_empty_map() {
    data.map.global G
    assert_ok 'data.map.ismap G'
    data.array.local K
    local n
    data.map.keys G K
    data.array.length K n
    assert_eq 0 "$n"
}

test_outlives_the_function() {
    _f() { data.map.global FG; data.map.set FG k v; }
    _f
    assert_ok 'data.map.ismap FG'
    data.map.get FG k R
    assert_eq v "$R"
}

test_taken_name_is_status_1() {
    data.map.global G
    data.map.set G k v
    assert_rc 1 'data.map.global G'
    data.map.get G k R; assert_eq v "$R" "the map is untouched"
    S=scalar
    assert_rc 1 'data.map.global S'
    assert_eq scalar "$S"
}

test_declare_is_the_same_function() {
    data.map.declare D
    assert_ok 'data.map.ismap D'
    assert_rc 1 'data.map.declare D'
    assert_rc 1 'data.map.global D'
}

test_bad_name_is_status_2() {
    assert_rc 2 'data.map.global 1bad'
    assert_rc 2 'data.map.global ""'
}

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=250 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 200 'data.map.global PG; data.map.undeclare PG' 'global + undeclare'
}
