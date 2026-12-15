# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.hex 00ff'
    assert_ok 'is.hex 0xFF'
    assert_ok 'is.hex 0X00aB'
}

test_rejects() {
    for s in 0f0 0x 0x0f0 xyz ''; do
        assert_fails "is.hex '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'is.hex'
    assert_rc 2 'is.hex 1 2'
}

test_perf() { assert_perf 50 500 'is.hex deadBEEF'; }
