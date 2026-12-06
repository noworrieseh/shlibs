# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.div
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.div i32 -7 2 r; assert_eq '-3' "$r" 'i32 -7 2'
}

test_vectors() {
    m_vectors fix.txt m.fix div
}

test_print() {
    assert_out '-3' 'm.fix.div i32 -7 2'
}

test_errors() {
    assert_rc 2 'm.fix.div'
    assert_rc 2 'm.fix.div i32 -7 2 r extra arguments'
    assert_rc 2 'm.fix.div i32 -7 2 1bad'
    r=old; m.fix.div i32 1 0 r; assert_eq 1 $? 'i32 1 0'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.div i32 -7 2 r'
}
