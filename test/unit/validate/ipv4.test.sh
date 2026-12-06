# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.ipv4 0.0.0.0'
    assert_ok 'validate.ipv4 192.0.2.1'
    assert_ok 'validate.ipv4 255.255.255.255'
}

test_rejects() {
    for s in 256.1.1.1 01.2.3.4 1.2.3 1.2.3.4.5 1.2.3.a ''; do
        assert_fails "validate.ipv4 '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.ipv4'
    assert_rc 2 'validate.ipv4 1 2'
}

test_perf() { assert_perf 250 500 'validate.ipv4 192.0.2.1'; }
