# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.creditcard 4111111111111111'
    s='4111 1111 1111 1111'; assert_ok "validate.creditcard '$s'"
    assert_ok 'validate.creditcard 6011111111111117'
}

test_rejects() {
    assert_fails 'validate.creditcard 4111111111111112' '[bad digit]'
    assert_fails 'validate.creditcard 79927398713' '[too short]'
    assert_fails 'validate.creditcard 12345678901234567890' '[too long]'
}

test_args() {
    assert_rc 2 'validate.creditcard'
    assert_rc 2 'validate.creditcard 1 2'
}

test_perf() { assert_perf 1000 200 'validate.creditcard 4111111111111111'; }
