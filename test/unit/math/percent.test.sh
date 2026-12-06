# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_values() {
    math.percent 1 4 r; assert_eq 25 "$r"
    math.percent 2.5 10 r; assert_eq 25 "$r"
    math.percent 10 10 r; assert_eq 100 "$r"
    math.percent 0 10 r; assert_eq 0 "$r"
}

test_errors() {
    assert_rc 1 'math.percent 1 0'
    assert_rc 1 'math.percent abc 4'
    assert_rc 1 'math.percent 1 xyz'
    assert_rc 2 'math.percent 1'
    assert_rc 2 'math.percent 1 4 5 6'
    assert_rc 2 'math.percent 1 4 "bad name"'
}

test_print() {
    assert_out 50 'math.percent 1 2'
}

test_perf() {
    assert_perf 1000 100 'math.percent 1 4 r'
}
