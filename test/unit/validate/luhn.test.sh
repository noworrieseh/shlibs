# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.luhn 79927398713'
    assert_ok 'validate.luhn 0'
    s='4111 1111 1111 1111'; assert_ok "validate.luhn '$s'"
    s='4111-1111-1111-1111'; assert_ok "validate.luhn '$s'"
}

test_rejects() {
    assert_fails 'validate.luhn 79927398710' '[bad digit]'
    assert_fails 'validate.luhn 123' '[too short]'
    assert_fails 'validate.luhn 4111111111111112' '[bad digit]'
    assert_fails 'validate.luhn 4111a11111111111' '[letter]'
}

test_args() {
    assert_rc 2 'validate.luhn'
    assert_rc 2 'validate.luhn 1 2'
}

test_perf() { assert_perf 1000 200 'validate.luhn 4111111111111111'; }
