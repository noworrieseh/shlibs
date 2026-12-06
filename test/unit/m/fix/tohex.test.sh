# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.tohex
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.tohex i8 -1 r; assert_eq 'ff' "$r" 'i8 -1'
}

test_vectors() {
    m_vectors fix.txt m.fix tohex
}

test_print() {
    assert_out 'ff' 'm.fix.tohex i8 -1'
}

test_errors() {
    assert_rc 2 'm.fix.tohex'
    assert_rc 2 'm.fix.tohex i8 -1 r extra arguments'
    assert_rc 2 'm.fix.tohex i8 -1 1bad'
    r=old; m.fix.tohex i8 128 r; assert_eq 2 $? 'i8 128'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.fix.tohex i8 -1 r'
}
