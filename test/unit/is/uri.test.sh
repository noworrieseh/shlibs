# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.uri http://example.com'
    assert_ok 'is.uri mailto:a@b.com'
    assert_ok 'is.uri urn:isbn:0451450523'
    assert_ok 'is.uri http://example.com/%41'
}

test_rejects() {
    assert_fails 'is.uri no-scheme' '[no scheme]'
    assert_fails 'is.uri http://example.com/%zz' '[bad escape]'
    s='http://exa mple.com'; assert_fails "is.uri '$s'" '[space]'
    assert_fails "is.uri ''" '[empty]'
}

test_args() {
    assert_rc 2 'is.uri'
    assert_rc 2 'is.uri a b'
}

test_perf() { assert_perf 1000 200 'is.uri http://example.com/a'; }
