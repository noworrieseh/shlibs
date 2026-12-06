# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.and
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.and u8 0xf0 0x3c r; assert_eq '48' "$r" 'u8 0xf0 0x3c'
}

test_vectors() {
    m_vectors fix.txt m.fix and
}

test_print() {
    assert_out '48' 'm.fix.and u8 0xf0 0x3c'
}

test_errors() {
    assert_rc 2 'm.fix.and'
    assert_rc 2 'm.fix.and u8 0xf0 0x3c r extra arguments'
    assert_rc 2 'm.fix.and u8 0xf0 0x3c 1bad'
    r=old; m.fix.and u8 256 1 r; assert_eq 2 $? 'u8 256 1'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.fix.and u8 0xf0 0x3c r'
}
