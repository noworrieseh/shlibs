# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.expr.lt

test_byte_order() {
    ext.tool.expr.lt B a; assert_eq 0 $?
    ext.tool.expr.lt a B; assert_eq 3 $?
    ext.tool.expr.lt 10 9; assert_eq 0 $?
}

test_strings_that_look_like_numbers_or_operators() {
    ext.tool.expr.lt 1 2; assert_eq 0 $?
    ext.tool.expr.lt '-' '+'; assert_eq 3 $?
}

test_wrong_argument_count_is_status_2() {
    ext.tool.expr.lt a; assert_eq 2 $?
}

test_missing_expr_is_status_1() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.expr.lt a b; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_perf() {
    assert_perf 12000 30 'ext.tool.expr.lt a b'
}
