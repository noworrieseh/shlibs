# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.not
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.not u8 0 r; assert_eq '255' "$r" 'u8 0'
}

test_vectors() {
    m_vectors fix.txt m.fix not
}

test_print() {
    assert_out '255' 'm.fix.not u8 0'
}

test_errors() {
    assert_rc 2 'm.fix.not'
    assert_rc 2 'm.fix.not u8 0 r extra arguments'
    assert_rc 2 'm.fix.not u8 0 1bad'
    r=old; m.fix.not u8 x r; assert_eq 2 $? 'u8 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.not u8 0 r'
}
