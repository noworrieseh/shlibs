# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_values() {
    math.abs -3.5 r; assert_eq 3.5 "$r"
    math.abs 3.5 r; assert_eq 3.5 "$r"
    math.abs -0 r; assert_eq 0 "$r"
    math.abs -2E+2 r; assert_eq 2E+2 "$r"
    math.abs .5 r; assert_eq .5 "$r"
}

test_errors() {
    assert_rc 1 'math.abs abc'
    assert_rc 1 'math.abs ""'
    assert_rc 2 'math.abs'
    assert_rc 2 'math.abs 1 2 3'
    assert_rc 2 'math.abs 1 "bad name"'
}

test_print() {
    assert_out 4.5 'math.abs -4.5'
}

test_perf() {
    assert_perf 250 200 'math.abs -3.5 r'
}
