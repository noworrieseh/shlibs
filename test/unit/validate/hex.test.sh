# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.hex 00ff'
    assert_ok 'validate.hex 0xFF'
    assert_ok 'validate.hex 0X00aB'
}

test_rejects() {
    for s in 0f0 0x 0x0f0 xyz ''; do
        assert_fails "validate.hex '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.hex'
    assert_rc 2 'validate.hex 1 2'
}

test_perf() { assert_perf 50 500 'validate.hex deadBEEF'; }
