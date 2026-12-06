# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.normalize
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.normalize 0012.500 r; assert_eq '12.5' "$r" '0012.500'
}

test_vectors() {
    m_vectors dec.txt m normalize
}

test_print() {
    assert_out '12.5' 'm.normalize 0012.500'
}

test_errors() {
    assert_rc 2 'm.normalize'
    assert_rc 2 'm.normalize 0012.500 r extra arguments'
    assert_rc 2 'm.normalize 0012.500 1bad'
    r=old; m.normalize 1..2 r; assert_eq 2 $? '1..2'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.normalize 0012.500 r'
}
