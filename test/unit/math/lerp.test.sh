# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_values() {
    math.lerp 0 10 0 r; assert_eq 0 "$r"
    math.lerp 0 10 1 r; assert_eq 10 "$r"
    math.lerp 0 10 .25 r; assert_eq 2.5 "$r"
    math.lerp 10 0 .25 r; assert_eq 7.5 "$r"
    math.lerp -2 2 .5 r; assert_eq 0 "$r"
}

test_errors() {
    assert_rc 1 'math.lerp abc 10 .5'
    assert_rc 1 'math.lerp 0 10 xyz'
    assert_rc 2 'math.lerp 0 10'
    assert_rc 2 'math.lerp 0 10 .5 1 2'
    assert_rc 2 'math.lerp 0 10 .5 "bad name"'
}

test_print() {
    assert_out 5 'math.lerp 0 10 .5'
}

test_perf() {
    assert_perf 5000 100 'math.lerp 0 10 .25 r'
}
