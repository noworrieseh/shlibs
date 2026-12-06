# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.hostname localhost'
    assert_ok 'validate.hostname example.com'
    assert_ok 'validate.hostname a-b.c-d.example.'
}

test_rejects() {
    for s in -bad.com bad-.com a..b example.com.. ''; do
        assert_fails "validate.hostname '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.hostname'
    assert_rc 2 'validate.hostname a b'
}

test_perf() { assert_perf 250 500 'validate.hostname example.com'; }
