# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.clamp

test_examples() {
    m.clamp 15 0 10 r; assert_eq '10' "$r" '15 0 10'
    m.clamp -5 0 10 r; assert_eq '0' "$r" '-5 0 10'
    m.clamp +05 0 10 r; assert_eq '+05' "$r" '+05 0 10'
    m.clamp 1.5e1 0 20 r; assert_eq '1.5e1' "$r" '1.5e1 0 20'
}

test_print() {
    assert_out '10' 'm.clamp 15 0 10'
}

test_errors() {
    assert_rc 2 'm.clamp'
    assert_rc 2 'm.clamp 15 0 10 r extra arguments'
    assert_rc 2 'm.clamp 15 0 10 1bad'
    r=old; m.clamp 1 10 0 r; assert_eq 2 $? '1 10 0'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.clamp 15 0 10 r'
}
