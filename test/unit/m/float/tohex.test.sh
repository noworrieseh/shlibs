# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.float.tohex
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.float.tohex f64 0.1 r; assert_eq '0x1.999999999999ap-4' "$r" 'f64 0.1'
}

test_vectors() {
    m_vectors float.txt m.float tohex
}

test_print() {
    assert_out '0x1.999999999999ap-4' 'm.float.tohex f64 0.1'
}

test_errors() {
    assert_rc 2 'm.float.tohex'
    assert_rc 2 'm.float.tohex f64 0.1 r extra arguments'
    assert_rc 2 'm.float.tohex f64 0.1 1bad'
    r=old; m.float.tohex f64 x r; assert_eq 2 $? 'f64 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 5000 20 'm.float.tohex f64 0x3fb999999999999a r'
}
