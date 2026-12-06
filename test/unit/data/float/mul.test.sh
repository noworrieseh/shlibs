# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.float

test_mul() {
    data.float.mul 1.5 3 r; assert_eq 4.5 "$r"
    data.float.mul -1.5 2 r; assert_eq -3 "$r"
    data.float.mul -1.5 -2 r; assert_eq 3 "$r"
    data.float.mul 0.25 0.5 r; assert_eq 0.125 "$r"
    data.float.mul 1e3 2.5 r; assert_eq 2500 "$r"
}

test_print() {
    assert_out 4.5 'data.float.mul 1.5 3'
}

test_errors() {
    assert_rc 2 'data.float.mul 1'
    assert_rc 2 'data.float.mul 1 x'
}

test_perf() {
    assert_perf 10000 50 'data.float.mul 1.5 3 r'
}
