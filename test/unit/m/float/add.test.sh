# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.float.add
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.float.add f64 0.1 0.2 r; assert_eq '0.30000000000000004' "$r" 'f64 0.1 0.2'
}

test_vectors() {
    m_vectors float.txt m.float add
}

test_print() {
    assert_out '0.30000000000000004' 'm.float.add f64 0.1 0.2'
}

test_errors() {
    assert_rc 2 'm.float.add'
    assert_rc 2 'm.float.add f64 0.1 0.2 r extra arguments'
    assert_rc 2 'm.float.add f64 0.1 0.2 1bad'
    r=old; m.float.add f64 x 1 r; assert_eq 2 $? 'f64 x 1'; assert_empty "$r" "OUTVAR emptied"
}

test_forms() {
    m.float.add f64 0x3fb999999999999a 0x3fc999999999999a r; assert_eq 0x3fd3333333333334 "$r" "bits in, bits out"
    m.float.add f64 0x1.999999999999ap-4 0.2 r; assert_eq 0x1.3333333333334p-2 "$r" "hex-float in, hex-float out"
    m.float.add f64 inf -inf r; assert_eq nan "$r"
    m.float.add f64 -0 -0 r; assert_eq -0 "$r"
    m.float.add f64 1 -1 r; assert_eq 0 "$r"
}

test_perf() {
    assert_perf 5000 20 'm.float.add f64 0x3fb999999999999a 0x3fc999999999999a r'
}
