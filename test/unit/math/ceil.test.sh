# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_values() {
    math.ceil 3.1 r; assert_eq 4 "$r"
    math.ceil -3.7 r; assert_eq -3 "$r"
    math.ceil 3 r; assert_eq 3 "$r"
    math.ceil -3 r; assert_eq -3 "$r"
    math.ceil .5 r; assert_eq 1 "$r"
    math.ceil -0.001 r; assert_eq 0 "$r"
}

test_errors() {
    assert_rc 1 'math.ceil abc'
    assert_rc 2 'math.ceil'
    assert_rc 2 'math.ceil 1 2 3'
    assert_rc 2 'math.ceil 1 "bad name"'
}

test_print() {
    assert_out 4 'math.ceil 3.2'
}

test_perf() {
    assert_perf 500 200 'math.ceil -3.7 r'
}
