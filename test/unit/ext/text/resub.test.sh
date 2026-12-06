# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.text.resub

test_replaces_into_outvar_or_prints() {
    ext.text.resub 'a+' 'X' 'baaac' _o; assert_eq bXc "$_o"
    _p=$(ext.text.resub 'a+' 'X' 'baaac'); assert_eq bXc "$_p"
}

test_a_bad_expression_is_status_2() {
    ext.text.resub 'a(' 'X' 'abc' _o 2>/dev/null; assert_eq 2 $?
}

test_bad_arguments_are_status_2() {
    ext.text.resub a b; _a=$?
    ext.text.resub a b c 'bad name'; _b=$?
    assert_eq 2 "$_a"; assert_eq 2 "$_b"
}

test_no_tool_is_status_3() {
    mkdir -p "$TEST_DIR/empty"; _o=stale
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.text.resub a b c _o; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"; assert_eq '' "$_o"
}

test_perf() {
    assert_perf 12000 30 'ext.text.resub a b banana _o'
}
