# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.eui64 00:11:22:33:44:55:66:77'
    assert_ok 'validate.eui64 00-11-22-33-44-55-66-77'
    assert_ok 'validate.eui64 0011.2233.4455.6677'
    assert_ok 'validate.eui64 0011223344556677'
}

test_rejects() {
    for s in 00:11:22:33:44:55:66 0011.2233.4455 00112233445566GG ''; do
        assert_fails "validate.eui64 '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.eui64'
    assert_rc 2 'validate.eui64 1 2'
}

test_perf() { assert_perf 500 500 'validate.eui64 00:11:22:33:44:55:66:77'; }
