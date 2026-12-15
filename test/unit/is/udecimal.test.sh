# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    for s in 0 5 010 0.25 3.000 1.5 12345678901234567890.0000001; do
        assert_ok "is.udecimal '$s'" "[$s]"
    done
}

test_rejects() {
    for s in '' . .5 5. 1.2.3 1..2 -1 +1 1e3 1E-3 inf nan 1,5 ' 1' '1 ' 0x10; do
        assert_fails "is.udecimal '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'is.udecimal'
    assert_rc 0 'is.udecimal 1 2'
}

test_perf() { assert_perf 50 500 'is.udecimal 0.25'; }
