# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.mod
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.mod -7 3 r; assert_eq '2' "$r" '-7 3'
}

test_vectors() {
    m_vectors dec.txt m mod
}

test_print() {
    assert_out '2' 'm.mod -7 3'
}

test_errors() {
    assert_rc 2 'm.mod'
    assert_rc 2 'm.mod -7 3 r extra arguments'
    assert_rc 2 'm.mod -7 3 1bad'
    r=old; m.mod 1 0 r; assert_eq 1 $? '1 0'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.mod -7 3 r'
}
