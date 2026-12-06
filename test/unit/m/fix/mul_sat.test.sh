# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.mul_sat
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.mul_sat i64 4294967296 4294967296 r; assert_eq '9223372036854775807' "$r" 'i64 4294967296 4294967296'
}

test_vectors() {
    m_vectors fix.txt m.fix mul_sat
}

test_print() {
    assert_out '9223372036854775807' 'm.fix.mul_sat i64 4294967296 4294967296'
}

test_errors() {
    assert_rc 2 'm.fix.mul_sat'
    assert_rc 2 'm.fix.mul_sat i64 4294967296 4294967296 r extra arguments'
    assert_rc 2 'm.fix.mul_sat i64 4294967296 4294967296 1bad'
    r=old; m.fix.mul_sat i8 x 1 r; assert_eq 2 $? 'i8 x 1'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.fix.mul_sat i64 4294967296 4294967296 r'
}
