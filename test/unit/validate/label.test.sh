# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.label a'
    assert_ok 'validate.label a-b'
    assert_ok 'validate.label xn--bcher-kva'
}

test_rejects() {
    for s in -a a- a..b ''; do
        assert_fails "validate.label '$s'" "[$s]"
    done
    s=abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefghijklmnopq
    assert_fails "validate.label '$s'" '[too long]'
}

test_args() {
    assert_rc 2 'validate.label'
    assert_rc 2 'validate.label a b'
}

test_perf() { assert_perf 50 500 'validate.label example'; }
