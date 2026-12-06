# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.int.lcm
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.int.lcm 4 6 r; assert_eq '12' "$r" '4 6'
}

test_vectors() {
    m_vectors int.txt m.int lcm
}

test_print() {
    assert_out '12' 'm.int.lcm 4 6'
}

test_errors() {
    assert_rc 2 'm.int.lcm'
    assert_rc 2 'm.int.lcm 4 6 r extra arguments'
    assert_rc 2 'm.int.lcm 4 6 1bad'
    r=old; m.int.lcm x 2 r; assert_eq 2 $? 'x 2'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.int.lcm 4 6 r'
}
