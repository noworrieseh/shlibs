# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.xor
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.xor i8 -1 1 r; assert_eq '-2' "$r" 'i8 -1 1'
}

test_vectors() {
    m_vectors fix.txt m.fix xor
}

test_print() {
    assert_out '-2' 'm.fix.xor i8 -1 1'
}

test_errors() {
    assert_rc 2 'm.fix.xor'
    assert_rc 2 'm.fix.xor i8 -1 1 r extra arguments'
    assert_rc 2 'm.fix.xor i8 -1 1 1bad'
    r=old; m.fix.xor i8 x 1 r; assert_eq 2 $? 'i8 x 1'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.fix.xor i8 -1 1 r'
}
