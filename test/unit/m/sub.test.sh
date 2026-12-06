# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.sub
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.sub 1 0.75 r; assert_eq '0.25' "$r" '1 0.75'
}

test_vectors() {
    m_vectors dec.txt m sub
}

test_print() {
    assert_out '0.25' 'm.sub 1 0.75'
}

test_errors() {
    assert_rc 2 'm.sub'
    assert_rc 2 'm.sub 1 0.75 r extra arguments'
    assert_rc 2 'm.sub 1 0.75 1bad'
    r=old; m.sub 1 x r; assert_eq 2 $? '1 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.sub 1 0.75 r'
}
