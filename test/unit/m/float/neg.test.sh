# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.float.neg
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.float.neg f64 0 r; assert_eq '-0' "$r" 'f64 0'
}

test_vectors() {
    m_vectors float.txt m.float neg
}

test_print() {
    assert_out '-0' 'm.float.neg f64 0'
}

test_errors() {
    assert_rc 2 'm.float.neg'
    assert_rc 2 'm.float.neg f64 0 r extra arguments'
    assert_rc 2 'm.float.neg f64 0 1bad'
    r=old; m.float.neg f64 x r; assert_eq 2 $? 'f64 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 5000 20 'm.float.neg f64 0x4000000000000000 r'
}
