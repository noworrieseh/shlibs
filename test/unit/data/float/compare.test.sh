# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.float

test_compare() {
    data.float.compare 1 2 r; assert_eq -1 "$r"
    data.float.compare 2 1 r; assert_eq 1 "$r"
    data.float.compare 1.50 1.5 r; assert_eq 0 "$r"
    data.float.compare -2 -1 r; assert_eq -1 "$r"
    data.float.compare -0 0 r; assert_eq 0 "$r"
    data.float.compare 1e3 999 r; assert_eq 1 "$r"
}

test_errors() {
    assert_rc 2 'data.float.compare 1'
    assert_rc 2 'data.float.compare 1 x'
}

test_perf() {
    assert_perf 10000 50 'data.float.compare 1.25 1.250 r'
}
