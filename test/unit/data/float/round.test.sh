# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.float

test_round() {
    data.float.round 3.14159 2 r; assert_eq 3.14 "$r"
    data.float.round 3.145 2 r; assert_eq 3.15 "$r"
    data.float.round -2.5 0 r; assert_eq -3 "$r"
    data.float.round 1.25e-3 3 r; assert_eq 0.001 "$r"
    data.float.round 9.999 2 r; assert_eq 10.00 "$r"
}

test_print() {
    assert_out 3.14 'data.float.round 3.14159 2'
}

test_errors() {
    assert_rc 2 'data.float.round 1'
    assert_rc 2 'data.float.round 1 x'
}

test_perf() {
    assert_perf 2500 50 'data.float.round 3.14159 2 r'
}
