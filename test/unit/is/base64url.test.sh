# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok "is.base64url ''"
    assert_ok 'is.base64url YWJj'
    assert_ok 'is.base64url YQ'
    assert_ok 'is.base64url YWJjZA'
    assert_ok 'is.base64url YQ=='
    assert_ok 'is.base64url -_8'
}

test_rejects() {
    for s in YQ= YQ=== a+b/ 'YWJj ZA'; do
        assert_fails "is.base64url '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'is.base64url'
    assert_rc 2 'is.base64url a b'
}

test_perf() { assert_perf 250 500 'is.base64url YWJjZA'; }
