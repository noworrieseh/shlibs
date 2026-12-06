# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_values() {
    math.clamp01 0.5 r; assert_eq 0.5 "$r"
    math.clamp01 1 r; assert_eq 1 "$r"
    math.clamp01 0 r; assert_eq 0 "$r"
    math.clamp01 -2 r; assert_eq 0 "$r"
    math.clamp01 1.001 r; assert_eq 1 "$r"
}

test_errors() {
    assert_rc 1 'math.clamp01 abc'
    assert_rc 2 'math.clamp01'
    assert_rc 2 'math.clamp01 1 2 3'
    assert_rc 2 'math.clamp01 1 "bad name"'
}

test_print() {
    assert_out 1 'math.clamp01 2'
}

test_perf() {
    assert_perf 500 200 'math.clamp01 1.5 r'
}
