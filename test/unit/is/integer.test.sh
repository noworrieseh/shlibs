# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.integer 0'
    assert_ok 'is.integer -0'
    assert_ok 'is.integer +007'
    assert_ok 'is.integer -42'
}

test_rejects() {
    for s in 1.0 1e3 ' 1' + ''; do
        assert_fails "is.integer '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'is.integer'
    assert_rc 2 'is.integer 1 2'
}

test_perf() { assert_perf 50 500 'is.integer 12345'; }
