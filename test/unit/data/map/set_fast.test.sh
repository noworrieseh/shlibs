# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map

setup() { data.map.global T; }
teardown() { data.map.undeclare T; }

test_sets_like_set() {
    data.map.set_fast T color blue
    data.map.set_fast T 'a b$(touch x)]*' 'v $(touch y)'
    data.map.get T color v; assert_eq blue "$v"
    data.map.get T 'a b$(touch x)]*' v; assert_eq 'v $(touch y)' "$v"
    assert_no_file x
    assert_no_file y
    data.map.set_fast T color red
    data.map.get T color v; assert_eq red "$v"
}

test_several_pairs() {
    data.map.global T
    data.map.set_fast T a 1 b '2 two' a 3
    data.map.get T a v; assert_eq 3 "$v" 'in order: the last a wins'
    data.map.get T b v; assert_eq '2 two' "$v"
}
test_perf() {
    case $TEST_SHELL in
        bash3|dash) assert_perf 250 500 'data.map.set_fast T color blue' ;;   # the checked data.map.set: 44 us
        *) assert_perf 50 500 'data.map.set_fast T color blue' ;;           # 3-6 us (bash 5, zsh)
    esac
}
