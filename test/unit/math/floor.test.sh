# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_values() {
    math.floor 3.7 r; assert_eq 3 "$r"
    math.floor -3.7 r; assert_eq -4 "$r"
    math.floor 3 r; assert_eq 3 "$r"
    math.floor -3 r; assert_eq -3 "$r"
    math.floor .5 r; assert_eq 0 "$r"
    math.floor -0.001 r; assert_eq -1 "$r"
    math.floor 1.25e-3 r; assert_eq 0 "$r"
}

test_errors() {
    assert_rc 1 'math.floor abc'
    assert_rc 1 'math.floor 1e999'
    assert_rc 2 'math.floor'
    assert_rc 2 'math.floor 1 2 3'
    assert_rc 2 'math.floor 1 "bad name"'
}

test_outvar() {
    r=stale
    assert_rc 1 'math.floor abc r'
    assert_empty "$r"
}

test_print() {
    assert_out -2 'math.floor -1.5'
}

test_perf() {
    assert_perf 500 200 'math.floor -3.7 r'
}
