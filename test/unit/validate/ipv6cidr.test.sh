# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.ipv6cidr ::/0'
    assert_ok 'validate.ipv6cidr 2001:db8::/32'
    assert_ok 'validate.ipv6cidr ::1/128'
}

test_rejects() {
    for s in :: 192.0.2.0/24 2001:db8::/129; do
        assert_fails "validate.ipv6cidr '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.ipv6cidr'
    assert_rc 2 'validate.ipv6cidr 1 2'
}

test_perf() { assert_perf 500 500 'validate.ipv6cidr 2001:db8::/32'; }
