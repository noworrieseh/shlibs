# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    for s in 1 -1.5 .5 1. 1e3 -2.5E-2 +0; do
        assert_ok "validate.number '$s'" "[$s]"
    done
}

test_rejects() {
    for s in . 1e 1.2.3 nan inf --1 1e2e3 ''; do
        assert_fails "validate.number '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.number'
    assert_rc 2 'validate.number 1 2'
}

test_perf() { assert_perf 250 500 'validate.number -2.5E-2'; }
