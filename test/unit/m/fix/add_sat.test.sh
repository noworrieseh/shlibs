# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.add_sat
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.add_sat i8 127 1 r; assert_eq '127' "$r" 'i8 127 1'
}

test_vectors() {
    m_vectors fix.txt m.fix add_sat
}

test_print() {
    assert_out '127' 'm.fix.add_sat i8 127 1'
}

test_errors() {
    assert_rc 2 'm.fix.add_sat'
    assert_rc 2 'm.fix.add_sat i8 127 1 r extra arguments'
    assert_rc 2 'm.fix.add_sat i8 127 1 1bad'
    r=old; m.fix.add_sat i8 x 1 r; assert_eq 2 $? 'i8 x 1'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.add_sat i8 127 1 r'
}
