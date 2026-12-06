# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.int.fromhex
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.int.fromhex 0xff r; assert_eq '255' "$r" '0xff'
}

test_vectors() {
    m_vectors int.txt m.int fromhex
}

test_print() {
    assert_out '255' 'm.int.fromhex 0xff'
}

test_errors() {
    assert_rc 2 'm.int.fromhex'
    assert_rc 2 'm.int.fromhex 0xff r extra arguments'
    assert_rc 2 'm.int.fromhex 0xff 1bad'
    r=old; m.int.fromhex 0xg r; assert_eq 2 $? '0xg'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 500 200 'm.int.fromhex 0xff r'
}
