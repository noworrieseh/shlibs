# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.float.sqrt
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.float.sqrt f64 2 r; assert_eq '1.4142135623730951' "$r" 'f64 2'
}

test_vectors() {
    m_vectors float.txt m.float sqrt
}

test_print() {
    assert_out '1.4142135623730951' 'm.float.sqrt f64 2'
}

test_errors() {
    assert_rc 2 'm.float.sqrt'
    assert_rc 2 'm.float.sqrt f64 2 r extra arguments'
    assert_rc 2 'm.float.sqrt f64 2 1bad'
    r=old; m.float.sqrt f64 x r; assert_eq 2 $? 'f64 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 10000 20 'm.float.sqrt f64 0x4000000000000000 r'
}
