# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.float.sub
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.float.sub f32 1 0.9 r; assert_eq '0.100000024' "$r" 'f32 1 0.9'
}

test_vectors() {
    m_vectors float.txt m.float sub
}

test_print() {
    assert_out '0.100000024' 'm.float.sub f32 1 0.9'
}

test_errors() {
    assert_rc 2 'm.float.sub'
    assert_rc 2 'm.float.sub f32 1 0.9 r extra arguments'
    assert_rc 2 'm.float.sub f32 1 0.9 1bad'
    r=old; m.float.sub f99 1 1 r; assert_eq 2 $? 'f99 1 1'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 10000 20 'm.float.sub f64 0x3fb999999999999a 0x3fc999999999999a r'
}
