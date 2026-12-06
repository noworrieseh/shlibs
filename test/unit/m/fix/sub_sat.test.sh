# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.sub_sat
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.sub_sat u8 3 5 r; assert_eq '0' "$r" 'u8 3 5'
}

test_vectors() {
    m_vectors fix.txt m.fix sub_sat
}

test_print() {
    assert_out '0' 'm.fix.sub_sat u8 3 5'
}

test_errors() {
    assert_rc 2 'm.fix.sub_sat'
    assert_rc 2 'm.fix.sub_sat u8 3 5 r extra arguments'
    assert_rc 2 'm.fix.sub_sat u8 3 5 1bad'
    r=old; m.fix.sub_sat i8 x 1 r; assert_eq 2 $? 'i8 x 1'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.sub_sat u8 3 5 r'
}
