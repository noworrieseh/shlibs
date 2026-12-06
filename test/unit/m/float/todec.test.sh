# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.float.todec
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.float.todec f64 0x3fb999999999999a r; assert_eq '0.1' "$r" 'f64 0x3fb999999999999a'
}

test_vectors() {
    m_vectors float.txt m.float todec
}

test_print() {
    assert_out '0.1' 'm.float.todec f64 0x3fb999999999999a'
}

test_errors() {
    assert_rc 2 'm.float.todec'
    assert_rc 2 'm.float.todec f64 0x3fb999999999999a r extra arguments'
    assert_rc 2 'm.float.todec f64 0x3fb999999999999a 1bad'
    r=old; m.float.todec f64 x r; assert_eq 2 $? 'f64 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 25000 20 'm.float.todec f64 0x3fb999999999999a r'
}
