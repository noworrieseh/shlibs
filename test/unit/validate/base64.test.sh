# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok "validate.base64 ''"
    assert_ok 'validate.base64 YWJj'
    assert_ok 'validate.base64 YQ=='
    assert_ok 'validate.base64 YWJjZA=='
}

test_rejects() {
    for s in YQ= YWJjZ Y=Q= 'YWJj=Zg==' 'YWJj ZA=='; do
        assert_fails "validate.base64 '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.base64'
    assert_rc 2 'validate.base64 a b'
}

test_perf() { assert_perf 250 500 'validate.base64 YWJjZA=='; }
