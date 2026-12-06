# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.add
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.add i8 100 27 r; assert_eq '127' "$r" 'i8 100 27'
}

test_vectors() {
    m_vectors fix.txt m.fix add
}

test_print() {
    assert_out '127' 'm.fix.add i8 100 27'
}

test_errors() {
    assert_rc 2 'm.fix.add'
    assert_rc 2 'm.fix.add i8 100 27 r extra arguments'
    assert_rc 2 'm.fix.add i8 100 27 1bad'
    r=old; m.fix.add i8 127 1 r; assert_eq 1 $? 'i8 127 1'; assert_empty "$r" "OUTVAR emptied"
}

test_i64_edges() {
    assert_rc 1 'm.fix.add i64 9223372036854775807 1 r'
    m.fix.add i64 -9223372036854775807 -1 r; assert_eq -9223372036854775808 "$r"
    assert_rc 1 'm.fix.add i64 -9223372036854775808 -1 r'
    m.fix.add u64 18446744073709551614 1 r; assert_eq 18446744073709551615 "$r"
    assert_rc 1 'm.fix.add u64 18446744073709551615 1 r'
}

test_perf() {
    assert_perf 1000 200 'm.fix.add i8 100 27 r'
}
