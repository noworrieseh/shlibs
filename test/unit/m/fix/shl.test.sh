# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.shl
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.shl i8 64 1 r; assert_eq '-128' "$r" 'i8 64 1'
}

test_vectors() {
    m_vectors fix.txt m.fix shl
}

test_print() {
    assert_out '-128' 'm.fix.shl i8 64 1'
}

test_errors() {
    assert_rc 2 'm.fix.shl'
    assert_rc 2 'm.fix.shl i8 64 1 r extra arguments'
    assert_rc 2 'm.fix.shl i8 64 1 1bad'
    r=old; m.fix.shl i8 1 8 r; assert_eq 2 $? 'i8 1 8'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.shl i8 64 1 r'
}
