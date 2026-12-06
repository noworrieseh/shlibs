# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.int.powmod
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.int.powmod 4 13 497 r; assert_eq '445' "$r" '4 13 497'
}

test_vectors() {
    m_vectors int.txt m.int powmod
}

test_print() {
    assert_out '445' 'm.int.powmod 4 13 497'
}

test_errors() {
    assert_rc 2 'm.int.powmod'
    assert_rc 2 'm.int.powmod 4 13 497 r extra arguments'
    assert_rc 2 'm.int.powmod 4 13 497 1bad'
    r=old; m.int.powmod 1 1 0 r; assert_eq 1 $? '1 1 0'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 5000 200 'm.int.powmod 4 13 497 r'
}
