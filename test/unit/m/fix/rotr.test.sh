# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.rotr
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.rotr u8 1 1 r; assert_eq '128' "$r" 'u8 1 1'
}

test_vectors() {
    m_vectors fix.txt m.fix rotr
}

test_print() {
    assert_out '128' 'm.fix.rotr u8 1 1'
}

test_errors() {
    assert_rc 2 'm.fix.rotr'
    assert_rc 2 'm.fix.rotr u8 1 1 r extra arguments'
    assert_rc 2 'm.fix.rotr u8 1 1 1bad'
    r=old; m.fix.rotr u8 1 8 r; assert_eq 2 $? 'u8 1 8'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.rotr u8 1 1 r'
}
