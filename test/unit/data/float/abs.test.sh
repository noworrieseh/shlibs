# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.float

test_abs() {
    data.float.abs -1.5 r; assert_eq 1.5 "$r"
    data.float.abs 1.5 r; assert_eq 1.5 "$r"
    data.float.abs -0 r; assert_eq 0 "$r"
}

test_print() {
    assert_out 1.5 'data.float.abs -1.5'
}

test_errors() {
    assert_rc 2 'data.float.abs'
    assert_rc 2 'data.float.abs 1 2 3'
}

test_perf() {
    assert_perf 2500 200 'data.float.abs -1.5 r'
}
