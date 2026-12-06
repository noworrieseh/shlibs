# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.mul
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.mul 1.5 1.5 r; assert_eq '2.25' "$r" '1.5 1.5'
}

test_vectors() {
    m_vectors dec.txt m mul
}

test_print() {
    assert_out '2.25' 'm.mul 1.5 1.5'
}

test_errors() {
    assert_rc 2 'm.mul'
    assert_rc 2 'm.mul 1.5 1.5 r extra arguments'
    assert_rc 2 'm.mul 1.5 1.5 1bad'
    r=old; m.mul 1 x r; assert_eq 2 $? '1 x'; assert_empty "$r" "OUTVAR emptied"
}

test_maxdigits() {
    assert_rc 0 'm.mul 1e9000 1e9000 r' "1e18000 is one digit: allowed"
    local SHLIBS_CFG_m_maxdigits=20
    assert_rc 1 'm.mul 12345678901 12345678901 r'
}

test_perf() {
    assert_perf 1000 200 'm.mul 1.5 1.5 r'
}
