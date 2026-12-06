# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.port 0'
    assert_ok 'validate.port 80'
    assert_ok 'validate.port 65535'
}

test_rejects() {
    for s in 65536 080 -1 1.0 ''; do
        assert_fails "validate.port '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.port'
    assert_rc 2 'validate.port 1 2'
}

test_perf() { assert_perf 100 500 'validate.port 8080'; }
