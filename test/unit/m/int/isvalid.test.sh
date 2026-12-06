# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.int.isvalid

test_examples() {
    assert_ok 'm.int.isvalid 12'
    assert_ok 'm.int.isvalid -0'
    assert_ok 'm.int.isvalid 1e3'
    assert_ok 'm.int.isvalid 2.0'
    assert_fails 'm.int.isvalid 2.5'
    assert_fails 'm.int.isvalid 0x10'
    assert_fails 'm.int.isvalid x'
}

test_errors() {
    assert_rc 2 'm.int.isvalid'
    assert_rc 2 'm.int.isvalid 12 x y z'
}

test_perf() {
    assert_perf 250 200 'm.int.isvalid 12'
}
