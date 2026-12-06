# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_values() {
    math.sign -0.001 r; assert_eq -1 "$r"
    math.sign 0 r; assert_eq 0 "$r"
    math.sign -0 r; assert_eq 0 "$r"
    math.sign 4.5 r; assert_eq 1 "$r"
    math.sign -2E+2 r; assert_eq -1 "$r"
}

test_errors() {
    assert_rc 1 'math.sign abc'
    assert_rc 1 'math.sign 1e999'
    assert_rc 2 'math.sign'
    assert_rc 2 'math.sign 1 2 3'
    assert_rc 2 'math.sign 1 "bad name"'
}

test_print() {
    assert_out -1 'math.sign -5'
}

test_perf() {
    assert_perf 500 200 'math.sign -3.7 r'
}
