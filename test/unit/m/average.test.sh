# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.average

test_examples() {
    m.average 1 2 r; assert_eq '1.5' "$r" '1 2'
    m.average 1 2 2 r; assert_eq '1.666666666666667' "$r" '1 2 2'
    m.average 2 4 6 r; assert_eq '4' "$r" '2 4 6'
}

test_print() {
    assert_out '1.5' 'm.average 1 2'
}

test_errors() {
    assert_rc 2 'm.average'
    assert_rc 2 'm.average 1 2 r extra arguments'
    assert_rc 2 'm.average 1 2 1bad'
    r=old; m.average 1 x r; assert_eq 2 $? '1 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 5000 200 'm.average 1 2 r'
}
