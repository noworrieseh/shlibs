# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.toword
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.toword u64 18446744073709551615 r; assert_eq '-1' "$r" 'u64 18446744073709551615'
}

test_vectors() {
    m_vectors fix.txt m.fix toword
}

test_print() {
    assert_out '-1' 'm.fix.toword u64 18446744073709551615'
}

test_errors() {
    assert_rc 2 'm.fix.toword'
    assert_rc 2 'm.fix.toword u64 18446744073709551615 r extra arguments'
    assert_rc 2 'm.fix.toword u64 18446744073709551615 1bad'
    r=old; m.fix.toword u64 -1 r; assert_eq 2 $? 'u64 -1'; assert_empty "$r" "OUTVAR emptied"
}

test_lowest() {
    m.fix.toword i64 0x8000000000000000 r; m_assert_minword_text "$r"
    assert_eq -9223372036854775807 "$(( r + 1 ))" "reads back as arithmetic"
    m.fix.toword i64 -9223372036854775808 r; m_assert_minword_text "$r"
    assert_eq -9223372036854775807 "$(( r + 1 ))" "reads back as arithmetic"
}

test_perf() {
    assert_perf 500 200 'm.fix.toword u64 18446744073709551615 r'
}
