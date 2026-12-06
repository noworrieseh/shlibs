# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.float

test_sub() {
    data.float.sub 2.5 1.25 r; assert_eq 1.25 "$r"
    data.float.sub 1.25 2.5 r; assert_eq -1.25 "$r"
    data.float.sub -1.5 -0.5 r; assert_eq -1 "$r"
    data.float.sub 1.5 1.5 r; assert_eq 0 "$r"
}

test_print() {
    assert_out 1.25 'data.float.sub 2.5 1.25'
}

test_errors() {
    assert_rc 2 'data.float.sub 1'
    assert_rc 2 'data.float.sub 1 x'
}

test_perf() {
    assert_perf 15000 50 'data.float.sub 2.5 1.25 r'
}
