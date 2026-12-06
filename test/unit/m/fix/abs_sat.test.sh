# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.abs_sat
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.abs_sat i16 -32768 r; assert_eq '32767' "$r" 'i16 -32768'
}

test_vectors() {
    m_vectors fix.txt m.fix abs_sat
}

test_print() {
    assert_out '32767' 'm.fix.abs_sat i16 -32768'
}

test_errors() {
    assert_rc 2 'm.fix.abs_sat'
    assert_rc 2 'm.fix.abs_sat i16 -32768 r extra arguments'
    assert_rc 2 'm.fix.abs_sat i16 -32768 1bad'
    r=old; m.fix.abs_sat i16 x r; assert_eq 2 $? 'i16 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.abs_sat i16 -32768 r'
}
