# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.ipv6cidr ::/0'
    assert_ok 'is.ipv6cidr 2001:db8::/32'
    assert_ok 'is.ipv6cidr ::1/128'
}

test_rejects() {
    for s in :: 192.0.2.0/24 2001:db8::/129; do
        assert_fails "is.ipv6cidr '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'is.ipv6cidr'
    assert_rc 2 'is.ipv6cidr 1 2'
}

test_perf() { assert_perf 500 500 'is.ipv6cidr 2001:db8::/32'; }
