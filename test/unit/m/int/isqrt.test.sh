# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.int.isqrt
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.int.isqrt 99 r; assert_eq '9' "$r" '99'
}

test_vectors() {
    m_vectors int.txt m.int isqrt
}

test_print() {
    assert_out '9' 'm.int.isqrt 99'
}

test_errors() {
    assert_rc 2 'm.int.isqrt'
    assert_rc 2 'm.int.isqrt 99 r extra arguments'
    assert_rc 2 'm.int.isqrt 99 1bad'
    r=old; m.int.isqrt -1 r; assert_eq 1 $? '-1'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 500 200 'm.int.isqrt 99 r'
}
