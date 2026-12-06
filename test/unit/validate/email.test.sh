# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.email user@example.com'
    assert_ok 'validate.email a.b+c@example.co.uk'
    s='"a b"@example.com'; assert_ok "validate.email '$s'"
    s='user@[192.0.2.1]'; assert_ok "validate.email '$s'"
    s='user@[::1]'; assert_ok "validate.email '$s'"
}

test_rejects() {
    for s in no-at a@@b.com a@ .a@example.com a..b@example.com; do
        assert_fails "validate.email '$s'" "[$s]"
    done
    s='a b@example.com'; assert_fails "validate.email '$s'" '[space]'
    s='"unclosed@example.com'; assert_fails "validate.email '$s'" '[quote]'
    s='"a"b"@example.com'; assert_fails "validate.email '$s'" '[quote]'
}

test_args() {
    assert_rc 2 'validate.email'
    assert_rc 2 'validate.email a b'
}

test_perf() { assert_perf 1000 200 'validate.email user@example.com'; }
