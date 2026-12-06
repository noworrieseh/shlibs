# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.float.cmp
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.float.cmp f64 -0 0 r; assert_eq '0' "$r" 'f64 -0 0'
}

test_vectors() {
    m_vectors float.txt m.float cmp
}

test_print() {
    assert_out '0' 'm.float.cmp f64 -0 0'
}

test_errors() {
    assert_rc 2 'm.float.cmp'
    assert_rc 2 'm.float.cmp f64 -0 0 r extra arguments'
    assert_rc 2 'm.float.cmp f64 -0 0 1bad'
    r=old; m.float.cmp f64 nan 1 r; assert_eq 1 $? 'f64 nan 1'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 10000 20 'm.float.cmp f64 0x3fb999999999999a 0x3fc999999999999a r'
}
