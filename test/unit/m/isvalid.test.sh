# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.isvalid

test_examples() {
    assert_ok 'm.isvalid 1.5'
    assert_ok 'm.isvalid -2'
    assert_ok 'm.isvalid .5'
    assert_ok 'm.isvalid 5.'
    assert_ok 'm.isvalid 1.25e-3'
    assert_ok 'm.isvalid +2E+2'
    assert_fails 'm.isvalid nan'
    assert_fails 'm.isvalid 0x10'
    assert_fails 'm.isvalid '\'''\'''
    assert_fails 'm.isvalid 1.2.3'
    assert_fails 'm.isvalid 1e'
    assert_fails 'm.isvalid -'
}

test_errors() {
    assert_rc 2 'm.isvalid'
    assert_rc 2 'm.isvalid 1.5 x y z'
}

test_perf() {
    assert_perf 250 200 'm.isvalid 1.5'
}
