# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math
# import: data.array

test_values() {
    math.sum 1 2 3 r; assert_eq 6 "$r"
    math.sum 1 2 3.5 r; assert_eq 6.5 "$r"
    math.sum -1 1 r; assert_eq 0 "$r"
    math.sum 5 r; assert_eq 5 "$r"
    math.sum .1 .2 r; assert_eq 0.3 "$r"
}

test_array() {
    data.array.global V
    data.array.append V 3 1 2
    math.sum V r; assert_eq 6 "$r"
    data.array.undeclare V
}

test_errors() {
    assert_rc 1 'math.sum 1 1.2.3'
    assert_rc 2 'math.sum'
    assert_rc 1 'math.sum 1 "bad name"'
}

test_outvar() {
    r=stale
    assert_rc 1 'math.sum 1 1.2.3 r'
    assert_empty "$r"
    math.sum 1 2 out; assert_eq 3 "$out"
    math.sum 1 xyz; assert_eq 1 "$xyz"
}

test_print() {
    assert_out 6 'math.sum 1 2 3'
}

test_perf() {
    assert_perf 5000 100 'math.sum 1 2 3 r'
}
