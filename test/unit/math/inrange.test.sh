# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_inside() {
    assert_ok 'math.inrange 5 0 10'
    assert_ok 'math.inrange 0 0 10'
    assert_ok 'math.inrange 10 0 10'
    assert_ok 'math.inrange .5 0 1'
}

test_outside() {
    assert_rc 1 'math.inrange -1 0 10'
    assert_rc 1 'math.inrange 11 0 10'
    assert_rc 1 'math.inrange abc 0 10'
}

test_errors() {
    assert_rc 2 'math.inrange 5 10 0'
    assert_rc 2 'math.inrange 5 0'
    assert_rc 2 'math.inrange 5 0 10 11'
}

test_perf() {
    assert_perf 1000 200 'math.inrange 5 0 10'
}
