# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.max
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.max u64 r; assert_eq '18446744073709551615' "$r" 'u64'
}

test_vectors() {
    m_vectors fix.txt m.fix max
}

test_print() {
    assert_out '18446744073709551615' 'm.fix.max u64'
}

test_errors() {
    assert_rc 2 'm.fix.max'
    assert_rc 2 'm.fix.max u64 r extra arguments'
    assert_rc 2 'm.fix.max u64 1bad'
    r=old; m.fix.max i9 r; assert_eq 2 $? 'i9'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 500 200 'm.fix.max u64 r'
}
