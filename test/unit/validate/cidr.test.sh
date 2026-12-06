# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.cidr 192.0.2.0/24'
    assert_ok 'validate.cidr 0.0.0.0/0'
    assert_ok 'validate.cidr 2001:db8::/32'
    assert_ok 'validate.cidr ::/128'
}

test_rejects() {
    for s in 192.0.2.0 192.0.2.0/33 2001:db8::/129 192.0.2.0/24/8 192.0.2.0/08 ''; do
        assert_fails "validate.cidr '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.cidr'
    assert_rc 2 'validate.cidr 1.2.3.0/24 extra'
}

test_perf() { assert_perf 250 500 'validate.cidr 192.0.2.0/24'; }
