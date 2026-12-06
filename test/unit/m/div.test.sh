# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.div
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.div 1 8 r; assert_eq '0.125' "$r" '1 8'
}

test_vectors() {
    m_vectors dec.txt m div
}

test_print() {
    assert_out '0.125' 'm.div 1 8'
}

test_errors() {
    assert_rc 2 'm.div'
    assert_rc 2 'm.div 1 8 r extra arguments'
    assert_rc 2 'm.div 1 8 1bad'
    r=old; m.div 1 0 r; assert_eq 1 $? '1 0'; assert_empty "$r" "OUTVAR emptied"
}

test_digits_setting() {
    m.div 2 3 r; assert_eq 0.6666666666666667 "$r"
    local SHLIBS_CFG_m_digits=5; m.div 2 3 r; assert_eq 0.66667 "$r"
    SHLIBS_CFG_m_digits=40; m.div 1 7 r; assert_eq 0.1428571428571428571428571428571428571429 "$r"
    SHLIBS_CFG_m_digits=0; assert_rc 2 'm.div 1 3 r'
    SHLIBS_CFG_m_digits=x; assert_rc 2 'm.div 1 3 r'
}

test_perf() {
    assert_perf 2500 200 'm.div 1 8 r'
}
