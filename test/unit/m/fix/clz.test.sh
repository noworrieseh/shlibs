# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.clz
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.clz u32 1 r; assert_eq '31' "$r" 'u32 1'
}

test_vectors() {
    m_vectors fix.txt m.fix clz
}

test_print() {
    assert_out '31' 'm.fix.clz u32 1'
}

test_errors() {
    assert_rc 2 'm.fix.clz'
    assert_rc 2 'm.fix.clz u32 1 r extra arguments'
    assert_rc 2 'm.fix.clz u32 1 1bad'
    r=old; m.fix.clz u32 x r; assert_eq 2 $? 'u32 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.fix.clz u32 1 r'
}
