# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    for s in true TRUE False yes NO on Off 1 0; do
        assert_ok "validate.bool '$s'" "[$s]"
    done
}

test_rejects() {
    for s in maybe '' 2 truthy; do
        assert_fails "validate.bool '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.bool'
    assert_rc 2 'validate.bool a b'
}

test_perf() { assert_perf 50 500 'validate.bool true'; }
