# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_values() {
    math.lcm 4 6 r; assert_eq 12 "$r"
    math.lcm -4 6 r; assert_eq 12 "$r"
    math.lcm 0 5 r; assert_eq 0 "$r"
    math.lcm 3 5 r; assert_eq 15 "$r"
    math.lcm 07 003 r; assert_eq 21 "$r"
}

test_errors() {
    assert_rc 1 'math.lcm 1.5 2'
    assert_rc 1 'math.lcm abc 2'
    assert_rc 2 'math.lcm 1'
    assert_rc 2 'math.lcm 1 2 3 4'
    assert_rc 2 'math.lcm 1 2 "bad name"'
}

test_print() {
    assert_out 12 'math.lcm 4 6'
}

test_perf() {
    assert_perf 500 200 'math.lcm 4 6 r'
}
