# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.url http://example.com'
    assert_ok 'is.url ftp://host/'
    s='https://user:pass@example.com:8080/a?b=c#d'; assert_ok "is.url '$s'"
    s='http://[::1]:80/x'; assert_ok "is.url '$s'"
}

test_rejects() {
    assert_fails 'is.url http://' '[empty host]'
    assert_fails 'is.url http://example.com:99999' '[port]'
    assert_fails 'is.url http://exa_mple.com' '[underscore]'
    s='http://[::1]80'; assert_fails "is.url '$s'" '[bracket]'
    s='http://exa mple.com'; assert_fails "is.url '$s'" '[space]'
}

test_args() {
    assert_rc 2 'is.url'
    assert_rc 2 'is.url a b'
}

test_perf() { assert_perf 1000 200 'is.url http://example.com/a'; }
