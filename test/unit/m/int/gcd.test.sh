# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.int.gcd
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.int.gcd 1071 462 r; assert_eq '21' "$r" '1071 462'
}

test_vectors() {
    m_vectors int.txt m.int gcd
}

test_print() {
    assert_out '21' 'm.int.gcd 1071 462'
}

test_errors() {
    assert_rc 2 'm.int.gcd'
    assert_rc 2 'm.int.gcd 1071 462 r extra arguments'
    assert_rc 2 'm.int.gcd 1071 462 1bad'
    r=old; m.int.gcd 1.5 2 r; assert_eq 2 $? '1.5 2'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 250 200 'm.int.gcd 1071 462 r'
}
