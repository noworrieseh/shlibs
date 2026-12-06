# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math
# import: data.array

test_values() {
    math.min 3 1 2 r; assert_eq 1 "$r"
    math.min -1 0 5 r; assert_eq -1 "$r"
    math.min .5 .25 r; assert_eq .25 "$r"
    math.min 5 r; assert_eq 5 "$r"
}

test_array() {
    data.array.global V
    data.array.append V 3 1 2
    math.min V r; assert_eq 1 "$r"
    data.array.undeclare V
}

test_errors() {
    assert_rc 1 'math.min 1 1.2.3'
    assert_rc 2 'math.min'
    assert_rc 1 'math.min 1 "bad name"'
}

test_print() {
    assert_out 1 'math.min 3 1 2'
}

test_perf() {
    assert_perf 5000 100 'math.min 3 1 2 r'
}
