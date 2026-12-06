# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.add
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.add 1.5 2.25 r; assert_eq '3.75' "$r" '1.5 2.25'
}

test_vectors() {
    m_vectors dec.txt m add
}

test_print() {
    assert_out '3.75' 'm.add 1.5 2.25'
}

test_errors() {
    assert_rc 2 'm.add'
    assert_rc 2 'm.add 1.5 2.25 r extra arguments'
    assert_rc 2 'm.add 1.5 2.25 1bad'
    r=old; m.add x 1 r; assert_eq 2 $? 'x 1'; assert_empty "$r" "OUTVAR emptied"
}

test_exact() {
    m.add 0.1 0.2 r; assert_eq 0.3 "$r"
    m.add 1e40 1 r; assert_eq 10000000000000000000000000000000000000001 "$r"
    m.add 1e21 0 r; assert_eq 1e21 "$r" "scientific past m.plain zeros"
    local SHLIBS_CFG_m_plain=30; m.add 1e21 0 r; assert_eq 1000000000000000000000 "$r" "m.plain setting"
    assert_rc 1 'm.add 1e100000 1 r'
}

test_perf() {
    assert_perf 1000 200 'm.add 1.5 2.25 r'
}
