# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.abs
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.abs -0.5 r; assert_eq '0.5' "$r" '-0.5'
}

test_vectors() {
    m_vectors dec.txt m abs
}

test_print() {
    assert_out '0.5' 'm.abs -0.5'
}

test_errors() {
    assert_rc 2 'm.abs'
    assert_rc 2 'm.abs -0.5 r extra arguments'
    assert_rc 2 'm.abs -0.5 1bad'
    r=old; m.abs x r; assert_eq 2 $? 'x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 250 200 'm.abs -0.5 r'
}
