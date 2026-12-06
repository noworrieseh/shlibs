# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    for s in 0 7 +007 42 12345678901234567890; do
        assert_ok "validate.uinteger '$s'" "[$s]"
    done
}

test_rejects() {
    for s in -1 -0 1.0 1e3 ' 1' + ''; do
        assert_fails "validate.uinteger '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.uinteger'
    assert_rc 2 'validate.uinteger 1 2'
}

test_perf() { assert_perf 50 500 'validate.uinteger 12345'; }
