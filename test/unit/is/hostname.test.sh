# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.hostname localhost'
    assert_ok 'is.hostname example.com'
    assert_ok 'is.hostname a-b.c-d.example.'
}

test_rejects() {
    for s in -bad.com bad-.com a..b example.com.. ''; do
        assert_fails "is.hostname '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'is.hostname'
    assert_rc 2 'is.hostname a b'
}

test_perf() { assert_perf 250 500 'is.hostname example.com'; }
