# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.cast
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.cast i8 200 r; assert_eq '-56' "$r" 'i8 200'
}

test_vectors() {
    m_vectors fix.txt m.fix cast
}

test_print() {
    assert_out '-56' 'm.fix.cast i8 200'
}

test_errors() {
    assert_rc 2 'm.fix.cast'
    assert_rc 2 'm.fix.cast i8 200 r extra arguments'
    assert_rc 2 'm.fix.cast i8 200 1bad'
    r=old; m.fix.cast i8 1.5 r; assert_eq 2 $? 'i8 1.5'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.fix.cast i8 200 r'
}
