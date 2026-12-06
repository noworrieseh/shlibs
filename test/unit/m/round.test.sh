# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.round
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.round 3.14159 2 r; assert_eq '3.14' "$r" '3.14159 2'
}

test_vectors() {
    m_vectors dec.txt m round
}

test_print() {
    assert_out '3.14' 'm.round 3.14159 2'
}

test_errors() {
    assert_rc 2 'm.round'
    assert_rc 2 'm.round 3.14159 2 r extra arguments'
    assert_rc 2 'm.round 3.14159 2 1bad'
    r=old; m.round x 2 r; assert_eq 2 $? 'x 2'; assert_empty "$r" "OUTVAR emptied"
}

test_data_float_regressions() {
    # data.float.round gave 0.10, 0.60 and 1.10 for these
    m.round 0.005 2 r; assert_eq 0.01 "$r"
    m.round 0.055 2 r; assert_eq 0.06 "$r"
    m.round 1.0051 2 r; assert_eq 1.01 "$r"
    m.round 1250 -2 r; assert_eq 1300 "$r"
    m.round 1.5 3 r; assert_eq 1.500 "$r"
    m.round -0.001 2 r; assert_eq 0.00 "$r" "no negative zero"
}

test_perf() {
    assert_perf 1000 200 'm.round 3.14159 2 r'
}
