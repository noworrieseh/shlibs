# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.tr.case

test_upper_and_lower() {
    ext.tool.tr.case upper C 'aBc 1' _o; assert_eq 'ABC 1' "$_o"
    ext.tool.tr.case lower C 'aBc 1' _o; assert_eq 'abc 1' "$_o"
}

test_trailing_newlines_are_kept() {
    ext.tool.tr.case upper C 'a
' _o
    assert_eq 'A
' "$_o"
}

test_another_first_word_is_status_2() {
    ext.tool.tr.case title C a _o; assert_eq 2 $?
}

test_missing_tr_is_status_1() {
    mkdir -p "$TEST_DIR/empty"; _o=stale
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.tr.case upper C a _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_perf() {
    assert_perf 12000 30 'ext.tool.tr.case upper C abc _o'
}
