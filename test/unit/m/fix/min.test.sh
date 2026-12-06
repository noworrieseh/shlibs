# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.min
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.min i8 r; assert_eq '-128' "$r" 'i8'
}

test_vectors() {
    m_vectors fix.txt m.fix min
}

test_print() {
    assert_out '-128' 'm.fix.min i8'
}

test_errors() {
    assert_rc 2 'm.fix.min'
    assert_rc 2 'm.fix.min i8 r extra arguments'
    assert_rc 2 'm.fix.min i8 1bad'
    r=old; m.fix.min i9 r; assert_eq 2 $? 'i9'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 250 200 'm.fix.min i8 r'
}
