# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.neg
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.neg 0.5 r; assert_eq '-0.5' "$r" '0.5'
}

test_vectors() {
    m_vectors dec.txt m neg
}

test_print() {
    assert_out '-0.5' 'm.neg 0.5'
}

test_errors() {
    assert_rc 2 'm.neg'
    assert_rc 2 'm.neg 0.5 r extra arguments'
    assert_rc 2 'm.neg 0.5 1bad'
    r=old; m.neg x r; assert_eq 2 $? 'x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 250 200 'm.neg 0.5 r'
}
