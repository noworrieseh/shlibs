# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_values() {
    math.pow 2 10 r; assert_eq 1024 "$r"
    math.pow 2 0 r; assert_eq 1 "$r"
    math.pow 2 -2 r; assert_eq 0.25 "$r"
    math.pow 1.5 2 r; assert_eq 2.25 "$r"
    math.pow -2 3 r; assert_eq -8 "$r"
    math.pow 5 1 r; assert_eq 5 "$r"
}

test_errors() {
    assert_rc 1 'math.pow abc 2'
    assert_rc 1 'math.pow 0 -1'
    assert_rc 1 'math.pow 2 31'
    assert_rc 2 'math.pow 2 x'
    assert_rc 2 'math.pow 2'
    assert_rc 2 'math.pow 2 3 4 5'
    assert_rc 2 'math.pow 2 3 "bad name"'
}

test_print() {
    assert_out 8 'math.pow 2 3'
}

test_perf() {
    assert_perf 5000 100 'math.pow 2 10 r'
}
