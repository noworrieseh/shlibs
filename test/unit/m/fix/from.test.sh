# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.from
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.from u8 255 r; assert_eq '255' "$r" 'u8 255'
}

test_vectors() {
    m_vectors fix.txt m.fix from
}

test_print() {
    assert_out '255' 'm.fix.from u8 255'
}

test_errors() {
    assert_rc 2 'm.fix.from'
    assert_rc 2 'm.fix.from u8 255 r extra arguments'
    assert_rc 2 'm.fix.from u8 255 1bad'
    r=old; m.fix.from u8 256 r; assert_eq 1 $? 'u8 256'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.from u8 255 r'
}
