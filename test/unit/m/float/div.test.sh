# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.float.div
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.float.div f64 1 3 r; assert_eq '0.3333333333333333' "$r" 'f64 1 3'
}

test_vectors() {
    m_vectors float.txt m.float div
}

test_print() {
    assert_out '0.3333333333333333' 'm.float.div f64 1 3'
}

test_errors() {
    assert_rc 2 'm.float.div'
    assert_rc 2 'm.float.div f64 1 3 r extra arguments'
    assert_rc 2 'm.float.div f64 1 3 1bad'
    r=old; m.float.div f64 1 x r; assert_eq 2 $? 'f64 1 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 10000 20 'm.float.div f64 0x3fb999999999999a 0x3fc999999999999a r'
}
