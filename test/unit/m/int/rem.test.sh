# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.int.rem
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.int.rem -7 2 r; assert_eq '-1' "$r" '-7 2'
}

test_vectors() {
    m_vectors int.txt m.int rem
}

test_print() {
    assert_out '-1' 'm.int.rem -7 2'
}

test_errors() {
    assert_rc 2 'm.int.rem'
    assert_rc 2 'm.int.rem -7 2 r extra arguments'
    assert_rc 2 'm.int.rem -7 2 1bad'
    r=old; m.int.rem 1 0 r; assert_eq 1 $? '1 0'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 250 200 'm.int.rem -7 2 r'
}
