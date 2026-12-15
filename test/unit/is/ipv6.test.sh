# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.ipv6 ::'
    assert_ok 'is.ipv6 ::1'
    assert_ok 'is.ipv6 2001:db8::1'
    assert_ok 'is.ipv6 1:2:3:4:5:6:7:8'
    assert_ok 'is.ipv6 ::ffff:192.0.2.1'
    assert_ok 'is.ipv6 1:2:3:4:5:6:192.0.2.1'
}

test_rejects() {
    for s in fe80::1%eth0 1:2:3:4:5:6:7 1::2::3 12345:: :::: 1:2:3:4:5:6:7:8:9 ''; do
        assert_fails "is.ipv6 '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'is.ipv6'
    assert_rc 2 'is.ipv6 ::1 ::2'
}

test_perf() { assert_perf 500 500 'is.ipv6 2001:db8::1'; }
