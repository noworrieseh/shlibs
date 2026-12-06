# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.min

test_examples() {
    m.min 3 +1.0 2 r; assert_eq '+1.0' "$r" '3 +1.0 2'
    m.min -1 -1.5 r; assert_eq '-1.5' "$r" '-1 -1.5'
    m.min 7 r; assert_eq '7' "$r" '7'
}

test_print() {
    assert_out '+1.0' 'm.min 3 +1.0 2'
}

test_errors() {
    assert_rc 2 'm.min'
    assert_rc 2 'm.min 3 +1.0 2 r extra arguments'
    assert_rc 2 'm.min 3 +1.0 2 1bad'
    r=old; m.min 1 x r; assert_eq 2 $? '1 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.min 3 +1.0 2 r'
}
