# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.sub
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.sub u8 5 3 r; assert_eq '2' "$r" 'u8 5 3'
}

test_vectors() {
    m_vectors fix.txt m.fix sub
}

test_print() {
    assert_out '2' 'm.fix.sub u8 5 3'
}

test_errors() {
    assert_rc 2 'm.fix.sub'
    assert_rc 2 'm.fix.sub u8 5 3 r extra arguments'
    assert_rc 2 'm.fix.sub u8 5 3 1bad'
    r=old; m.fix.sub u8 3 5 r; assert_eq 1 $? 'u8 3 5'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.sub u8 5 3 r'
}
