# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.uri http://example.com'
    assert_ok 'validate.uri mailto:a@b.com'
    assert_ok 'validate.uri urn:isbn:0451450523'
    assert_ok 'validate.uri http://example.com/%41'
}

test_rejects() {
    assert_fails 'validate.uri no-scheme' '[no scheme]'
    assert_fails 'validate.uri http://example.com/%zz' '[bad escape]'
    s='http://exa mple.com'; assert_fails "validate.uri '$s'" '[space]'
    assert_fails "validate.uri ''" '[empty]'
}

test_args() {
    assert_rc 2 'validate.uri'
    assert_rc 2 'validate.uri a b'
}

test_perf() { assert_perf 1000 200 'validate.uri http://example.com/a'; }
