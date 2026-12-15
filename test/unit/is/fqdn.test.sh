# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.fqdn example.com'
    assert_ok 'is.fqdn xn--bcher-kva.example.'
}

test_rejects() {
    for s in localhost 1.2.3.4 example.123 -bad.com a..b ''; do
        assert_fails "is.fqdn '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'is.fqdn'
    assert_rc 2 'is.fqdn a b'
}

test_perf() { assert_perf 250 500 'is.fqdn example.com'; }
