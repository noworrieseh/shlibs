# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok "validate.base64url ''"
    assert_ok 'validate.base64url YWJj'
    assert_ok 'validate.base64url YQ'
    assert_ok 'validate.base64url YWJjZA'
    assert_ok 'validate.base64url YQ=='
    assert_ok 'validate.base64url -_8'
}

test_rejects() {
    for s in YQ= YQ=== a+b/ 'YWJj ZA'; do
        assert_fails "validate.base64url '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.base64url'
    assert_rc 2 'validate.base64url a b'
}

test_perf() { assert_perf 250 500 'validate.base64url YWJjZA'; }
