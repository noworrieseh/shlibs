# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_values() {
    math.trunc 3.7 r; assert_eq 3 "$r"
    math.trunc -3.7 r; assert_eq -3 "$r"
    math.trunc .9 r; assert_eq 0 "$r"
    math.trunc -.9 r; assert_eq 0 "$r"
    math.trunc 5. r; assert_eq 5 "$r"
}

test_errors() {
    assert_rc 1 'math.trunc abc'
    assert_rc 2 'math.trunc'
    assert_rc 2 'math.trunc 1 2 3'
    assert_rc 2 'math.trunc 1 "bad name"'
}

test_print() {
    assert_out -3 'math.trunc -3.9'
}

test_perf() {
    assert_perf 500 200 'math.trunc -3.7 r'
}
