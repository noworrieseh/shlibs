# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.mul
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.mul i32 1000 1000 r; assert_eq '1000000' "$r" 'i32 1000 1000'
}

test_vectors() {
    m_vectors fix.txt m.fix mul
}

test_print() {
    assert_out '1000000' 'm.fix.mul i32 1000 1000'
}

test_errors() {
    assert_rc 2 'm.fix.mul'
    assert_rc 2 'm.fix.mul i32 1000 1000 r extra arguments'
    assert_rc 2 'm.fix.mul i32 1000 1000 1bad'
    r=old; m.fix.mul i32 65536 65536 r; assert_eq 1 $? 'i32 65536 65536'; assert_empty "$r" "OUTVAR emptied"
}

test_64_edges() {
    m.fix.mul i64 3037000499 3037000499 r; assert_eq 9223372030926249001 "$r"
    assert_rc 1 'm.fix.mul i64 3037000500 3037000500 r'
    assert_rc 1 'm.fix.mul i64 -9223372036854775808 -1 r'
    m.fix.mul u64 4294967295 4294967297 r; assert_eq 18446744073709551615 "$r"
    assert_rc 1 'm.fix.mul u64 4294967296 4294967296 r'
}

test_perf() {
    assert_perf 1000 200 'm.fix.mul i32 1000 1000 r'
}
