# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.quantize
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.quantize 2.5 0 half_even r; assert_eq '2' "$r" '2.5 0 half_even'
}

test_vectors() {
    m_vectors dec.txt m quantize
}

test_print() {
    assert_out '2' 'm.quantize 2.5 0 half_even'
}

test_errors() {
    assert_rc 2 'm.quantize'
    assert_rc 2 'm.quantize 2.5 0 half_even r extra arguments'
    assert_rc 2 'm.quantize 2.5 0 half_even 1bad'
    r=old; m.quantize 2.5 0 sideways r; assert_eq 2 $? '2.5 0 sideways'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.quantize 2.5 0 half_even r'
}
