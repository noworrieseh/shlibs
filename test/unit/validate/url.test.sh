# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.url http://example.com'
    assert_ok 'validate.url ftp://host/'
    s='https://user:pass@example.com:8080/a?b=c#d'; assert_ok "validate.url '$s'"
    s='http://[::1]:80/x'; assert_ok "validate.url '$s'"
}

test_rejects() {
    assert_fails 'validate.url http://' '[empty host]'
    assert_fails 'validate.url http://example.com:99999' '[port]'
    assert_fails 'validate.url http://exa_mple.com' '[underscore]'
    s='http://[::1]80'; assert_fails "validate.url '$s'" '[bracket]'
    s='http://exa mple.com'; assert_fails "validate.url '$s'" '[space]'
}

test_args() {
    assert_rc 2 'validate.url'
    assert_rc 2 'validate.url a b'
}

test_perf() { assert_perf 1000 200 'validate.url http://example.com/a'; }
