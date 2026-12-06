# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.float

test_div() {
    data.float.div 1 2 r; assert_eq 0.5 "$r"
    data.float.div 1 3 r; assert_eq 0.3333333333333333 "$r"
    data.float.div -1 4 r; assert_eq -0.25 "$r"
    data.float.div 1.5 0.5 r; assert_eq 3 "$r"
    data.float.div 1e3 2.5 r; assert_eq 400 "$r"
}

test_print() {
    assert_out 0.5 'data.float.div 1 2'
}

test_errors() {
    assert_rc 1 'data.float.div 1 0'
    assert_rc 2 'data.float.div 1'
    assert_rc 2 'data.float.div 1 x'
}

test_setting() {
    SHLIBS_CFG_DATA_FLOAT_DIV_DIGITS=4 data.float.div 1 3 r
    assert_eq 0.3333 "$r"
}

test_perf() {
    assert_perf 100000 10 'data.float.div 1 3 r'
}
