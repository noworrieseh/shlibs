# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.neg
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.neg i8 5 r; assert_eq '-5' "$r" 'i8 5'
}

test_vectors() {
    m_vectors fix.txt m.fix neg
}

test_print() {
    assert_out '-5' 'm.fix.neg i8 5'
}

test_errors() {
    assert_rc 2 'm.fix.neg'
    assert_rc 2 'm.fix.neg i8 5 r extra arguments'
    assert_rc 2 'm.fix.neg i8 5 1bad'
    r=old; m.fix.neg i8 -128 r; assert_eq 1 $? 'i8 -128'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.fix.neg i8 5 r'
}
