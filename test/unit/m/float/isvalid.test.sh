# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.float.isvalid

test_examples() {
    assert_ok 'm.float.isvalid f64 1.5'
    assert_ok 'm.float.isvalid f64 NaN'
    assert_ok 'm.float.isvalid f32 -Infinity'
    assert_ok 'm.float.isvalid f64 0x1.8p+1'
    assert_ok 'm.float.isvalid f32 0x3fc00000'
    assert_fails 'm.float.isvalid f32 0x3fc0'
    assert_fails 'm.float.isvalid f64 x'
    assert_fails 'm.float.isvalid f64 0x1.8'
}

test_errors() {
    assert_rc 2 'm.float.isvalid'
    assert_rc 2 'm.float.isvalid f64 1.5 x y z'
}

test_perf() {
    assert_perf 5000 50 'm.float.isvalid f64 1.5'
}
