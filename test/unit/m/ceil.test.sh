# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.ceil
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.ceil -2.5 r; assert_eq '-2' "$r" '-2.5'
}

test_vectors() {
    m_vectors dec.txt m ceil
}

test_print() {
    assert_out '-2' 'm.ceil -2.5'
}

test_errors() {
    assert_rc 2 'm.ceil'
    assert_rc 2 'm.ceil -2.5 r extra arguments'
    assert_rc 2 'm.ceil -2.5 1bad'
    r=old; m.ceil x r; assert_eq 2 $? 'x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 250 200 'm.ceil -2.5 r'
}
