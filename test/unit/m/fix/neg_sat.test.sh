# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.neg_sat
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.neg_sat i8 -128 r; assert_eq '127' "$r" 'i8 -128'
}

test_vectors() {
    m_vectors fix.txt m.fix neg_sat
}

test_print() {
    assert_out '127' 'm.fix.neg_sat i8 -128'
}

test_errors() {
    assert_rc 2 'm.fix.neg_sat'
    assert_rc 2 'm.fix.neg_sat i8 -128 r extra arguments'
    assert_rc 2 'm.fix.neg_sat i8 -128 1bad'
    r=old; m.fix.neg_sat i8 x r; assert_eq 2 $? 'i8 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.neg_sat i8 -128 r'
}
