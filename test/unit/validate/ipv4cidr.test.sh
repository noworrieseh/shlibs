# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.ipv4cidr 0.0.0.0/0'
    assert_ok 'validate.ipv4cidr 192.0.2.0/24'
}

test_rejects() {
    for s in 192.0.2.0 192.0.2.0/33 ::/0; do
        assert_fails "validate.ipv4cidr '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.ipv4cidr'
    assert_rc 2 'validate.ipv4cidr 1 2'
}

test_perf() { assert_perf 250 500 'validate.ipv4cidr 192.0.2.0/24'; }
