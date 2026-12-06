# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_values() {
    math.modulo 7 3 r; assert_eq 1 "$r"
    math.modulo -7 3 r; assert_eq 2 "$r"
    math.modulo 7 -3 r; assert_eq -2 "$r"
    math.modulo -7 -3 r; assert_eq -1 "$r"
    math.modulo 5.5 2 r; assert_eq 1.5 "$r"
    math.modulo 0.1 0.3 r; assert_eq 0.1 "$r"
}

test_errors() {
    assert_rc 2 'math.modulo 7 0'
    assert_rc 1 'math.modulo abc 3'
    assert_rc 1 'math.modulo 7 xyz'
    assert_rc 2 'math.modulo 7'
    assert_rc 2 'math.modulo 7 3 4 5'
    assert_rc 2 'math.modulo 7 3 "bad name"'
}

test_print() {
    assert_out 1 'math.modulo 7 3'
}

test_perf() {
    assert_perf 1000 200 'math.modulo -7 3 r'
}
