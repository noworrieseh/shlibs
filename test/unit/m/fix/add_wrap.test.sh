# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.add_wrap
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.add_wrap i8 127 1 r; assert_eq '-128' "$r" 'i8 127 1'
}

test_vectors() {
    m_vectors fix.txt m.fix add_wrap
}

test_print() {
    assert_out '-128' 'm.fix.add_wrap i8 127 1'
}

test_errors() {
    assert_rc 2 'm.fix.add_wrap'
    assert_rc 2 'm.fix.add_wrap i8 127 1 r extra arguments'
    assert_rc 2 'm.fix.add_wrap i8 127 1 1bad'
    r=old; m.fix.add_wrap i8 x 1 r; assert_eq 2 $? 'i8 x 1'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.add_wrap i8 127 1 r'
}
