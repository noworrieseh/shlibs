# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.netmask 0.0.0.0'
    assert_ok 'is.netmask 255.255.255.0'
    assert_ok 'is.netmask 255.254.0.0'
    assert_ok 'is.netmask 255.255.255.255'
}

test_rejects() {
    for s in 255.0.255.0 254.128.0.0 254.192.0.0 255.255.255.1 ''; do
        assert_fails "is.netmask '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'is.netmask'
    assert_rc 2 'is.netmask 1 2'
}

test_perf() { assert_perf 250 500 'is.netmask 255.255.255.0'; }
