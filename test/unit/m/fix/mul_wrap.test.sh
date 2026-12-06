# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.mul_wrap
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.mul_wrap u32 65536 65536 r; assert_eq '0' "$r" 'u32 65536 65536'
}

test_vectors() {
    m_vectors fix.txt m.fix mul_wrap
}

test_print() {
    assert_out '0' 'm.fix.mul_wrap u32 65536 65536'
}

test_errors() {
    assert_rc 2 'm.fix.mul_wrap'
    assert_rc 2 'm.fix.mul_wrap u32 65536 65536 r extra arguments'
    assert_rc 2 'm.fix.mul_wrap u32 65536 65536 1bad'
    r=old; m.fix.mul_wrap i8 x 1 r; assert_eq 2 $? 'i8 x 1'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.mul_wrap u32 65536 65536 r'
}
