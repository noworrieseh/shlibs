# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.email user@example.com'
    assert_ok 'is.email a.b+c@example.co.uk'
    s='"a b"@example.com'; assert_ok "is.email '$s'"
    s='user@[192.0.2.1]'; assert_ok "is.email '$s'"
    s='user@[::1]'; assert_ok "is.email '$s'"
}

test_rejects() {
    for s in no-at a@@b.com a@ .a@example.com a..b@example.com; do
        assert_fails "is.email '$s'" "[$s]"
    done
    s='a b@example.com'; assert_fails "is.email '$s'" '[space]'
    s='"unclosed@example.com'; assert_fails "is.email '$s'" '[quote]'
    s='"a"b"@example.com'; assert_fails "is.email '$s'" '[quote]'
}

test_args() {
    assert_rc 2 'is.email'
    assert_rc 2 'is.email a b'
}

test_perf() { assert_perf 1000 200 'is.email user@example.com'; }
