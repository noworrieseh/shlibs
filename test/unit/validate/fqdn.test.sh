# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.fqdn example.com'
    assert_ok 'validate.fqdn xn--bcher-kva.example.'
}

test_rejects() {
    for s in localhost 1.2.3.4 example.123 -bad.com a..b ''; do
        assert_fails "validate.fqdn '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.fqdn'
    assert_rc 2 'validate.fqdn a b'
}

test_perf() { assert_perf 250 500 'validate.fqdn example.com'; }
