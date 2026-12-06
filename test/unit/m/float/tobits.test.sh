# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.float.tobits
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.float.tobits f32 1.5 r; assert_eq '3fc00000' "$r" 'f32 1.5'
}

test_vectors() {
    m_vectors float.txt m.float tobits
}

test_print() {
    assert_out '3fc00000' 'm.float.tobits f32 1.5'
}

test_errors() {
    assert_rc 2 'm.float.tobits'
    assert_rc 2 'm.float.tobits f32 1.5 r extra arguments'
    assert_rc 2 'm.float.tobits f32 1.5 1bad'
    r=old; m.float.tobits f32 0x3fc0 r; assert_eq 2 $? 'f32 0x3fc0'; assert_empty "$r" "OUTVAR emptied"
}

test_bounds() {
    # data.float.tobits took 43 s for 1e2000; the decimal exponent alone decides it now
    m.float.tobits f64 1e2000 r; assert_eq 7ff0000000000000 "$r"
    m.float.tobits f64 -1e-2000 r; assert_eq 8000000000000000 "$r"
    m.float.tobits f64 1e300 r; assert_eq 7e37e43c8800759c "$r"
}

test_perf() {
    assert_perf 10000 20 'm.float.tobits f64 0.1 r'
}
