# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_values() {
    math.gcd 12 18 r; assert_eq 6 "$r"
    math.gcd -12 18 r; assert_eq 6 "$r"
    math.gcd 0 5 r; assert_eq 5 "$r"
    math.gcd 0 0 r; assert_eq 0 "$r"
    math.gcd 07 003 r; assert_eq 1 "$r"
    math.gcd 17 5 r; assert_eq 1 "$r"
}

test_errors() {
    assert_rc 1 'math.gcd 1.5 2'
    assert_rc 1 'math.gcd abc 2'
    assert_rc 2 'math.gcd 1'
    assert_rc 2 'math.gcd 1 2 3 4'
    assert_rc 2 'math.gcd 1 2 "bad name"'
}

test_print() {
    assert_out 6 'math.gcd 12 18'
}

test_perf() {
    assert_perf 250 200 'math.gcd 12 18 r'
}
