# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.creditcard 4111111111111111'
    s='4111 1111 1111 1111'; assert_ok "is.creditcard '$s'"
    assert_ok 'is.creditcard 6011111111111117'
}

test_rejects() {
    assert_fails 'is.creditcard 4111111111111112' '[bad digit]'
    assert_fails 'is.creditcard 79927398713' '[too short]'
    assert_fails 'is.creditcard 12345678901234567890' '[too long]'
}

test_args() {
    assert_rc 2 'is.creditcard'
    assert_rc 2 'is.creditcard 1 2'
}

test_perf() { assert_perf 1000 200 'is.creditcard 4111111111111111'; }
