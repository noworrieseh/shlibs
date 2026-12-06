# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_values() {
    math.sqrt 0 r; assert_eq 0 "$r"
    math.sqrt 1 r; assert_eq 1 "$r"
    math.sqrt 17 r; assert_eq 4 "$r"
    math.sqrt 144 r; assert_eq 12 "$r"
    math.sqrt 0009 r; assert_eq 3 "$r"
    math.sqrt 999999999999999999 r; assert_eq 999999999 "$r"
}

test_errors() {
    assert_rc 1 'math.sqrt -1'
    assert_rc 1 'math.sqrt 1.5'
    assert_rc 1 'math.sqrt abc'
    assert_rc 2 'math.sqrt'
    assert_rc 2 'math.sqrt 9 10 11'
    assert_rc 2 'math.sqrt 9 "bad name"'
}

test_print() {
    assert_out 4 'math.sqrt 17'
}

test_perf() {
    assert_perf 500 100 'math.sqrt 144 r'
}
