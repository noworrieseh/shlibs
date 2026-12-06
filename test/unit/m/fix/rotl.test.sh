# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.rotl
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.rotl u32 0x80000001 1 r; assert_eq '3' "$r" 'u32 0x80000001 1'
}

test_vectors() {
    m_vectors fix.txt m.fix rotl
}

test_print() {
    assert_out '3' 'm.fix.rotl u32 0x80000001 1'
}

test_errors() {
    assert_rc 2 'm.fix.rotl'
    assert_rc 2 'm.fix.rotl u32 0x80000001 1 r extra arguments'
    assert_rc 2 'm.fix.rotl u32 0x80000001 1 1bad'
    r=old; m.fix.rotl u32 1 32 r; assert_eq 2 $? 'u32 1 32'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.fix.rotl u32 0x80000001 1 r'
}
