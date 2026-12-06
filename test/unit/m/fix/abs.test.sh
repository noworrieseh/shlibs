# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.abs
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.abs i16 -300 r; assert_eq '300' "$r" 'i16 -300'
}

test_vectors() {
    m_vectors fix.txt m.fix abs
}

test_print() {
    assert_out '300' 'm.fix.abs i16 -300'
}

test_errors() {
    assert_rc 2 'm.fix.abs'
    assert_rc 2 'm.fix.abs i16 -300 r extra arguments'
    assert_rc 2 'm.fix.abs i16 -300 1bad'
    r=old; m.fix.abs i16 -32768 r; assert_eq 1 $? 'i16 -32768'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.abs i16 -300 r'
}
