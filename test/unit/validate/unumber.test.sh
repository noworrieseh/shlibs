# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    for s in 0 1 .5 1. 2.5 1e3 1e-3 +0; do
        assert_ok "validate.unumber '$s'" "[$s]"
    done
}

test_rejects() {
    for s in -1 -0.5 -0 . 1e 1.2.3 nan inf ''; do
        assert_fails "validate.unumber '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.unumber'
    assert_rc 2 'validate.unumber 1 2'
}

test_perf() { assert_perf 250 500 'validate.unumber 2.5e-2'; }
