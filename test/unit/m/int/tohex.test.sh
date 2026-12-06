# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.int.tohex
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.int.tohex 255 r; assert_eq 'ff' "$r" '255'
}

test_vectors() {
    m_vectors int.txt m.int tohex
}

test_print() {
    assert_out 'ff' 'm.int.tohex 255'
}

test_errors() {
    assert_rc 2 'm.int.tohex'
    assert_rc 2 'm.int.tohex 255 r extra arguments'
    assert_rc 2 'm.int.tohex 255 1bad'
    r=old; m.int.tohex 1.5 r; assert_eq 2 $? '1.5'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.int.tohex 255 r'
}
