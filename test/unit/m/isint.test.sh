# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.isint

test_examples() {
    assert_ok 'm.isint 3'
    assert_ok 'm.isint -0'
    assert_ok 'm.isint 2.0'
    assert_ok 'm.isint 1e3'
    assert_fails 'm.isint 2.5'
    assert_fails 'm.isint 1e-3'
    assert_fails 'm.isint x'
}

test_errors() {
    assert_rc 2 'm.isint'
    assert_rc 2 'm.isint 3 x y z'
}

test_perf() {
    assert_perf 250 200 'm.isint 3'
}
