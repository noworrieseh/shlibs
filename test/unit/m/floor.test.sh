# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.floor
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.floor -2.5 r; assert_eq '-3' "$r" '-2.5'
}

test_vectors() {
    m_vectors dec.txt m floor
}

test_print() {
    assert_out '-3' 'm.floor -2.5'
}

test_errors() {
    assert_rc 2 'm.floor'
    assert_rc 2 'm.floor -2.5 r extra arguments'
    assert_rc 2 'm.floor -2.5 1bad'
    r=old; m.floor x r; assert_eq 2 $? 'x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 250 200 'm.floor -2.5 r'
}
