# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.pow
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.pow 1.5 3 r; assert_eq '3.375' "$r" '1.5 3'
}

test_vectors() {
    m_vectors dec.txt m pow
}

test_print() {
    assert_out '3.375' 'm.pow 1.5 3'
}

test_errors() {
    assert_rc 2 'm.pow'
    assert_rc 2 'm.pow 1.5 3 r extra arguments'
    assert_rc 2 'm.pow 1.5 3 1bad'
    r=old; m.pow 0 -1 r; assert_eq 1 $? '0 -1'; assert_empty "$r" "OUTVAR emptied"
}

test_math_regression() {
    # math.pow gave 1 (its operands lost all but three decimals)
    m.pow 1.0001 10 r; assert_eq 1.0010004501200210025202100120004500100001 "$r"
    m.pow 2 -2 r; assert_eq 0.25 "$r"
    m.pow 7 0 r; assert_eq 1 "$r"
    assert_rc 2 'm.pow 2 0.5 r'
}

test_perf() {
    assert_perf 2500 200 'm.pow 1.5 3 r'
}
