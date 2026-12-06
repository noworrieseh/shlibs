# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.integer 0'
    assert_ok 'validate.integer -0'
    assert_ok 'validate.integer +007'
    assert_ok 'validate.integer -42'
}

test_rejects() {
    for s in 1.0 1e3 ' 1' + ''; do
        assert_fails "validate.integer '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.integer'
    assert_rc 2 'validate.integer 1 2'
}

test_perf() { assert_perf 50 500 'validate.integer 12345'; }
