# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.ip 192.0.2.1'
    assert_ok 'validate.ip ::1'
}

test_rejects() {
    for s in abc 1.2.3 1::2::3 ''; do
        assert_fails "validate.ip '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.ip'
    assert_rc 2 'validate.ip 1 2'
}

test_perf() { assert_perf 250 500 'validate.ip 192.0.2.1'; }
