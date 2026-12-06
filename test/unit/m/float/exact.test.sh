# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.float.exact
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.float.exact f32 0.1 r; assert_eq '0.100000001490116119384765625' "$r" 'f32 0.1'
}

test_vectors() {
    m_vectors float.txt m.float exact
}

test_print() {
    assert_out '0.100000001490116119384765625' 'm.float.exact f32 0.1'
}

test_errors() {
    assert_rc 2 'm.float.exact'
    assert_rc 2 'm.float.exact f32 0.1 r extra arguments'
    assert_rc 2 'm.float.exact f32 0.1 1bad'
    r=old; m.float.exact f32 x r; assert_eq 2 $? 'f32 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 5000 20 'm.float.exact f32 0x3dcccccd r'
}
