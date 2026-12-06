# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.float.abs
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.float.abs f16 -1.5 r; assert_eq '1.5' "$r" 'f16 -1.5'
}

test_vectors() {
    m_vectors float.txt m.float abs
}

test_print() {
    assert_out '1.5' 'm.float.abs f16 -1.5'
}

test_errors() {
    assert_rc 2 'm.float.abs'
    assert_rc 2 'm.float.abs f16 -1.5 r extra arguments'
    assert_rc 2 'm.float.abs f16 -1.5 1bad'
    r=old; m.float.abs f16 x r; assert_eq 2 $? 'f16 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 20 'm.float.abs f64 0xc000000000000000 r'
}
