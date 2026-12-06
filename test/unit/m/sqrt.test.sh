# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.sqrt
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.sqrt 2.25 r; assert_eq '1.5' "$r" '2.25'
}

test_vectors() {
    m_vectors dec.txt m sqrt
}

test_print() {
    assert_out '1.5' 'm.sqrt 2.25'
}

test_errors() {
    assert_rc 2 'm.sqrt'
    assert_rc 2 'm.sqrt 2.25 r extra arguments'
    assert_rc 2 'm.sqrt 2.25 1bad'
    r=old; m.sqrt -1 r; assert_eq 1 $? '-1'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 25000 200 'm.sqrt 2.25 r'
}
