# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.float

test_normalize() {
    data.float.normalize 0012.500 r; assert_eq 12.5 "$r"
    data.float.normalize -0.000 r; assert_eq -0 "$r"
    data.float.normalize 1.25e3 r; assert_eq 1250 "$r"
    data.float.normalize 1e-3 r; assert_eq 0.001 "$r"
}

test_print() {
    assert_out 12.5 'data.float.normalize 0012.500'
}

test_errors() {
    assert_rc 2 'data.float.normalize 1.2.3'
    assert_rc 2 'data.float.normalize 1 bad name'
}

test_perf() {
    assert_perf 2500 200 'data.float.normalize 0012.500 r'
}
