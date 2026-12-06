# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.rem
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.rem i32 -7 2 r; assert_eq '-1' "$r" 'i32 -7 2'
}

test_vectors() {
    m_vectors fix.txt m.fix rem
}

test_print() {
    assert_out '-1' 'm.fix.rem i32 -7 2'
}

test_errors() {
    assert_rc 2 'm.fix.rem'
    assert_rc 2 'm.fix.rem i32 -7 2 r extra arguments'
    assert_rc 2 'm.fix.rem i32 -7 2 1bad'
    r=old; m.fix.rem i32 1 0 r; assert_eq 1 $? 'i32 1 0'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.rem i32 -7 2 r'
}
