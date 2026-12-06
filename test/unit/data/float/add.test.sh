# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.float

test_add() {
    data.float.add 1.25 2.5 r; assert_eq 3.75 "$r"
    data.float.add -1.5 0.5 r; assert_eq -1 "$r"
    data.float.add 1e3 2.5 r; assert_eq 1002.5 "$r"
    data.float.add -0 -0 r; assert_eq -0 "$r"
    data.float.add -1.5 1.5 r; assert_eq 0 "$r"
}

test_print() {
    assert_out 3.75 'data.float.add 1.25 2.5'
}

test_errors() {
    assert_rc 2 'data.float.add 1'
    assert_rc 2 'data.float.add 1 x'
}

test_perf() {
    assert_perf 15000 50 'data.float.add 1.25 2.5 r'
}
