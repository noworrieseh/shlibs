# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.sign
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.sign -0.5 r; assert_eq '-1' "$r" '-0.5'
}

test_vectors() {
    m_vectors dec.txt m sign
}

test_print() {
    assert_out '-1' 'm.sign -0.5'
}

test_errors() {
    assert_rc 2 'm.sign'
    assert_rc 2 'm.sign -0.5 r extra arguments'
    assert_rc 2 'm.sign -0.5 1bad'
    r=old; m.sign x r; assert_eq 2 $? 'x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 250 200 'm.sign -0.5 r'
}
