# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.abs_wrap
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.abs_wrap i16 -32768 r; assert_eq '-32768' "$r" 'i16 -32768'
}

test_vectors() {
    m_vectors fix.txt m.fix abs_wrap
}

test_print() {
    assert_out '-32768' 'm.fix.abs_wrap i16 -32768'
}

test_errors() {
    assert_rc 2 'm.fix.abs_wrap'
    assert_rc 2 'm.fix.abs_wrap i16 -32768 r extra arguments'
    assert_rc 2 'm.fix.abs_wrap i16 -32768 1bad'
    r=old; m.fix.abs_wrap i16 x r; assert_eq 2 $? 'i16 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.fix.abs_wrap i16 -32768 r'
}
