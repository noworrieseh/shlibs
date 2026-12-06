# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.float.mul
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.float.mul f64 0x3ff8000000000000 0x4000000000000000 r; assert_eq '0x4008000000000000' "$r" 'f64 0x3ff8000000000000 0x4000000000000000'
}

test_vectors() {
    m_vectors float.txt m.float mul
}

test_print() {
    assert_out '0x4008000000000000' 'm.float.mul f64 0x3ff8000000000000 0x4000000000000000'
}

test_errors() {
    assert_rc 2 'm.float.mul'
    assert_rc 2 'm.float.mul f64 0x3ff8000000000000 0x4000000000000000 r extra arguments'
    assert_rc 2 'm.float.mul f64 0x3ff8000000000000 0x4000000000000000 1bad'
    r=old; m.float.mul f64 1 x r; assert_eq 2 $? 'f64 1 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 10000 20 'm.float.mul f64 0x3fb999999999999a 0x3fc999999999999a r'
}
