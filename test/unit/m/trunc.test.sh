# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.trunc
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.trunc -2.5 r; assert_eq '-2' "$r" '-2.5'
}

test_vectors() {
    m_vectors dec.txt m trunc
}

test_print() {
    assert_out '-2' 'm.trunc -2.5'
}

test_errors() {
    assert_rc 2 'm.trunc'
    assert_rc 2 'm.trunc -2.5 r extra arguments'
    assert_rc 2 'm.trunc -2.5 1bad'
    r=old; m.trunc x r; assert_eq 2 $? 'x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 250 200 'm.trunc -2.5 r'
}
