# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.ctz
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.ctz u16 0 r; assert_eq '16' "$r" 'u16 0'
}

test_vectors() {
    m_vectors fix.txt m.fix ctz
}

test_print() {
    assert_out '16' 'm.fix.ctz u16 0'
}

test_errors() {
    assert_rc 2 'm.fix.ctz'
    assert_rc 2 'm.fix.ctz u16 0 r extra arguments'
    assert_rc 2 'm.fix.ctz u16 0 1bad'
    r=old; m.fix.ctz u16 x r; assert_eq 2 $? 'u16 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.fix.ctz u16 0 r'
}
