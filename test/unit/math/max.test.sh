# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math
# import: data.array

test_values() {
    math.max 3 1 2 r; assert_eq 3 "$r"
    math.max -1 0 5 r; assert_eq 5 "$r"
    math.max .5 .25 r; assert_eq .5 "$r"
    math.max 5 r; assert_eq 5 "$r"
}

test_array() {
    data.array.global V
    data.array.append V 3 1 2
    math.max V r; assert_eq 3 "$r"
    data.array.undeclare V
}

test_errors() {
    assert_rc 1 'math.max 1 1.2.3'
    assert_rc 2 'math.max'
    assert_rc 1 'math.max 1 "bad name"'
}

test_print() {
    assert_out 3 'math.max 3 1 2'
}

test_perf() {
    assert_perf 5000 100 'math.max 3 1 2 r'
}
