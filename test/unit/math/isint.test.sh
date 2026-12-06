# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_predicate() {
    assert_ok 'math.isint 12'
    assert_ok 'math.isint -12'
    assert_ok 'math.isint +0'
    assert_rc 1 'math.isint 1.2'
    assert_rc 1 'math.isint 1e2'
    assert_rc 1 'math.isint abc'
    assert_rc 1 'math.isint ""'
}

test_errors() {
    assert_rc 2 'math.isint'
    assert_rc 2 'math.isint 1 2'
}

test_perf() {
    assert_perf 250 200 'math.isint 12345'
}
