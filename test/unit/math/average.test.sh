# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math
# import: data.array

test_values() {
    math.average 1 2 3 r; assert_eq 2 "$r"
    math.average 1 2 r; assert_eq 1.5 "$r"
    math.average 1 2 2 r; assert_eq 1.666667 "$r"
    math.average 5 r; assert_eq 5 "$r"
    math.average -1 1 r; assert_eq 0 "$r"
}

test_array() {
    data.array.global V
    data.array.append V 2 4 6
    math.average V r; assert_eq 4 "$r"
    data.array.undeclare V
}

test_errors() {
    assert_rc 1 'math.average 1 1.2.3'
    assert_rc 2 'math.average'
    assert_rc 1 'math.average 1 "bad name"'
}

test_print() {
    assert_out 2 'math.average 1 2 3'
}

test_perf() {
    assert_perf 1500 100 'math.average 1 2 3 r'
}
