# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.or
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.or u8 0xf0 0x0f r; assert_eq '255' "$r" 'u8 0xf0 0x0f'
}

test_vectors() {
    m_vectors fix.txt m.fix or
}

test_print() {
    assert_out '255' 'm.fix.or u8 0xf0 0x0f'
}

test_errors() {
    assert_rc 2 'm.fix.or'
    assert_rc 2 'm.fix.or u8 0xf0 0x0f r extra arguments'
    assert_rc 2 'm.fix.or u8 0xf0 0x0f 1bad'
    r=old; m.fix.or u8 x 1 r; assert_eq 2 $? 'u8 x 1'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.fix.or u8 0xf0 0x0f r'
}
