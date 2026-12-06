# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.text.case

test_upper_and_lower() {
    ext.text.case upper C 'aBc 1' _o; assert_eq 'ABC 1' "$_o"
    ext.text.case lower C 'aBc 1' _o; assert_eq 'abc 1' "$_o"
}

test_trailing_newlines_are_kept() {
    ext.text.case upper C 'a
' _o
    assert_eq 'A
' "$_o"
}

test_bad_arguments_are_status_2() {
    ext.text.case title C a _o; _a=$?
    ext.text.case upper C; _b=$?
    ext.text.case upper C a 'bad name'; _c=$?
    assert_eq 2 "$_a"; assert_eq 2 "$_b"; assert_eq 2 "$_c"
}

test_perf() {
    assert_perf 12000 30 'ext.text.case upper C abc _o'
}
