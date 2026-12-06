# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.fromword
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.fromword u64 -1 r; assert_eq '18446744073709551615' "$r" 'u64 -1'
}

test_vectors() {
    m_vectors fix.txt m.fix fromword
}

test_print() {
    assert_out '18446744073709551615' 'm.fix.fromword u64 -1'
}

test_errors() {
    assert_rc 2 'm.fix.fromword'
    assert_rc 2 'm.fix.fromword u64 -1 r extra arguments'
    assert_rc 2 'm.fix.fromword u64 -1 1bad'
    r=old; m.fix.fromword u64 1.5 r; assert_eq 2 $? 'u64 1.5'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 500 200 'm.fix.fromword u64 -1 r'
}
