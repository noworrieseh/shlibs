# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok "is.base64 ''"
    assert_ok 'is.base64 YWJj'
    assert_ok 'is.base64 YQ=='
    assert_ok 'is.base64 YWJjZA=='
}

test_rejects() {
    for s in YQ= YWJjZ Y=Q= 'YWJj=Zg==' 'YWJj ZA=='; do
        assert_fails "is.base64 '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'is.base64'
    assert_rc 2 'is.base64 a b'
}

test_perf() { assert_perf 250 500 'is.base64 YWJjZA=='; }
