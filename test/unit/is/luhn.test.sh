# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.luhn 79927398713'
    assert_ok 'is.luhn 0'
    s='4111 1111 1111 1111'; assert_ok "is.luhn '$s'"
    s='4111-1111-1111-1111'; assert_ok "is.luhn '$s'"
}

test_rejects() {
    assert_fails 'is.luhn 79927398710' '[bad digit]'
    assert_fails 'is.luhn 123' '[too short]'
    assert_fails 'is.luhn 4111111111111112' '[bad digit]'
    assert_fails 'is.luhn 4111a11111111111' '[letter]'
}

test_args() {
    assert_rc 2 'is.luhn'
    assert_rc 2 'is.luhn 1 2'
}

test_perf() { assert_perf 1000 200 'is.luhn 4111111111111111'; }
