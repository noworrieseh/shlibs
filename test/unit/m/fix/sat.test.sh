# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.sat
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.sat u8 300 r; assert_eq '255' "$r" 'u8 300'
}

test_vectors() {
    m_vectors fix.txt m.fix sat
}

test_print() {
    assert_out '255' 'm.fix.sat u8 300'
}

test_errors() {
    assert_rc 2 'm.fix.sat'
    assert_rc 2 'm.fix.sat u8 300 r extra arguments'
    assert_rc 2 'm.fix.sat u8 300 1bad'
    r=old; m.fix.sat u8 x r; assert_eq 2 $? 'u8 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.sat u8 300 r'
}
