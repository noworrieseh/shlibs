# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_places() {
    math.round 3.14159 2 r; assert_eq 3.14 "$r"
    math.round 3.14159 0 r; assert_eq 3 "$r"
    math.round 9.999 2 r; assert_eq 10.00 "$r"
    math.round .5 3 r; assert_eq 0.500 "$r"
    math.round 1.25e-3 5 r; assert_eq 0.00125 "$r"
}

test_halves_away_from_zero() {
    math.round 2.5 0 r; assert_eq 3 "$r"
    math.round -2.5 0 r; assert_eq -3 "$r"
    math.round 1.005 2 r; assert_eq 1.01 "$r"
    math.round -1.005 2 r; assert_eq -1.01 "$r"
}

test_negative_digits() {
    math.round 1250 -2 r; assert_eq 1300 "$r"
    math.round 1249 -2 r; assert_eq 1200 "$r"
    math.round -1250 -2 r; assert_eq -1300 "$r"
    math.round 5 -2 r; assert_eq 0 "$r"
    math.round 9.5 -1 r; assert_eq 10 "$r"
}

test_errors() {
    assert_rc 1 'math.round abc 2'
    assert_rc 2 'math.round 1 x'
    assert_rc 2 'math.round 1'
    assert_rc 2 'math.round 1 2 3 4'
    assert_rc 2 'math.round 1 2 "bad name"'
}

test_print() {
    assert_out 3.14 'math.round 3.14159 2'
}

test_perf() {
    assert_perf 500 200 'math.round 3.14159 2 r'
}
