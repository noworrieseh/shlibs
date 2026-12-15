# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.port 0'
    assert_ok 'is.port 80'
    assert_ok 'is.port 65535'
}

test_rejects() {
    for s in 65536 080 -1 1.0 ''; do
        assert_fails "is.port '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'is.port'
    assert_rc 2 'is.port 1 2'
}

test_perf() { assert_perf 100 500 'is.port 8080'; }
