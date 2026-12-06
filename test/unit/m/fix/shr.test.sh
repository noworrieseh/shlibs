# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.shr
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.shr i8 -128 7 r; assert_eq '-1' "$r" 'i8 -128 7'
}

test_vectors() {
    m_vectors fix.txt m.fix shr
}

test_print() {
    assert_out '-1' 'm.fix.shr i8 -128 7'
}

test_errors() {
    assert_rc 2 'm.fix.shr'
    assert_rc 2 'm.fix.shr i8 -128 7 r extra arguments'
    assert_rc 2 'm.fix.shr i8 -128 7 1bad'
    r=old; m.fix.shr i8 1 8 r; assert_eq 2 $? 'i8 1 8'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.shr i8 -128 7 r'
}
