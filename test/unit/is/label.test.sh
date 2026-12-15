# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.label a'
    assert_ok 'is.label a-b'
    assert_ok 'is.label xn--bcher-kva'
}

test_rejects() {
    for s in -a a- a..b ''; do
        assert_fails "is.label '$s'" "[$s]"
    done
    s=abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefghijklmnopq
    assert_fails "is.label '$s'" '[too long]'
}

test_args() {
    assert_rc 2 'is.label'
    assert_rc 2 'is.label a b'
}

test_perf() { assert_perf 50 500 'is.label example'; }
