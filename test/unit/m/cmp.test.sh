# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.cmp
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.cmp 1.50 1.5e0 r; assert_eq '0' "$r" '1.50 1.5e0'
}

test_vectors() {
    m_vectors dec.txt m cmp
}

test_print() {
    assert_out '0' 'm.cmp 1.50 1.5e0'
}

test_errors() {
    assert_rc 2 'm.cmp'
    assert_rc 2 'm.cmp 1.50 1.5e0 r extra arguments'
    assert_rc 2 'm.cmp 1.50 1.5e0 1bad'
    r=old; m.cmp 1 x r; assert_eq 2 $? '1 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.cmp 1.50 1.5e0 r'
}
