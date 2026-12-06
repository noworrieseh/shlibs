# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.sum

test_examples() {
    m.sum 1 2 3.5 r; assert_eq '6.5' "$r" '1 2 3.5'
    m.sum 0.1 0.2 r; assert_eq '0.3' "$r" '0.1 0.2'
    m.sum 1e30 1 r; assert_eq '1000000000000000000000000000001' "$r" '1e30 1'
}

test_print() {
    assert_out '6.5' 'm.sum 1 2 3.5'
}

test_errors() {
    assert_rc 2 'm.sum'
    assert_rc 2 'm.sum 1 2 3.5 r extra arguments'
    assert_rc 2 'm.sum 1 2 3.5 1bad'
    r=old; m.sum 1 x r; assert_eq 2 $? '1 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.sum 1 2 3.5 r'
}
