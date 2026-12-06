# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.float.class
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.float.class f64 5e-324 r; assert_eq 'subnormal' "$r" 'f64 5e-324'
}

test_vectors() {
    m_vectors float.txt m.float class
}

test_print() {
    assert_out 'subnormal' 'm.float.class f64 5e-324'
}

test_errors() {
    assert_rc 2 'm.float.class'
    assert_rc 2 'm.float.class f64 5e-324 r extra arguments'
    assert_rc 2 'm.float.class f64 5e-324 1bad'
    r=old; m.float.class f64 x r; assert_eq 2 $? 'f64 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 20 'm.float.class f64 0x0000000000000001 r'
}
