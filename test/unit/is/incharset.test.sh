# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is.incharset

test_values() {
    assert_ok "is.incharset a abc"
    assert_ok "is.incharset abc abcdef"
    assert_ok "is.incharset - 'a-b'"
    assert_ok "is.incharset 'a-b' 'a-b'"
}

test_rejects() {
    assert_fails "is.incharset z abc"
    assert_fails "is.incharset abz abc"
    assert_fails "is.incharset '' abc"
}

test_args() {
    assert_rc 2 'is.incharset a'
    assert_rc 2 'is.incharset a b c'
    assert_rc 2 'is.incharset'
}

test_perf() {
    assert_perf 100 200 "is.incharset hello abcdefghijklmnopqrstuvwxyz"
}
