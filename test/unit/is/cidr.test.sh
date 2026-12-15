# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.cidr 192.0.2.0/24'
    assert_ok 'is.cidr 0.0.0.0/0'
    assert_ok 'is.cidr 2001:db8::/32'
    assert_ok 'is.cidr ::/128'
}

test_rejects() {
    for s in 192.0.2.0 192.0.2.0/33 2001:db8::/129 192.0.2.0/24/8 192.0.2.0/08 ''; do
        assert_fails "is.cidr '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'is.cidr'
    assert_rc 2 'is.cidr 1.2.3.0/24 extra'
}

test_perf() { assert_perf 250 500 'is.cidr 192.0.2.0/24'; }
