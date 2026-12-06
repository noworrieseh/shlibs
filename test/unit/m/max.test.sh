# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.max

test_examples() {
    m.max 3 +1.0 2 r; assert_eq '3' "$r" '3 +1.0 2'
    m.max 1e3 999 r; assert_eq '1e3' "$r" '1e3 999'
    m.max 7 r; assert_eq '7' "$r" '7'
}

test_print() {
    assert_out '3' 'm.max 3 +1.0 2'
}

test_errors() {
    assert_rc 2 'm.max'
    assert_rc 2 'm.max 3 +1.0 2 r extra arguments'
    assert_rc 2 'm.max 3 +1.0 2 1bad'
    r=old; m.max 1 x r; assert_eq 2 $? '1 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.max 3 +1.0 2 r'
}
