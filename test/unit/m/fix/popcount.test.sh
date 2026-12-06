# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.popcount
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.popcount u64 0xffffffffffffffff r; assert_eq '64' "$r" 'u64 0xffffffffffffffff'
}

test_vectors() {
    m_vectors fix.txt m.fix popcount
}

test_print() {
    assert_out '64' 'm.fix.popcount u64 0xffffffffffffffff'
}

test_errors() {
    assert_rc 2 'm.fix.popcount'
    assert_rc 2 'm.fix.popcount u64 0xffffffffffffffff r extra arguments'
    assert_rc 2 'm.fix.popcount u64 0xffffffffffffffff 1bad'
    r=old; m.fix.popcount u64 -1 r; assert_eq 2 $? 'u64 -1'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.popcount u64 0xffffffffffffffff r'
}
