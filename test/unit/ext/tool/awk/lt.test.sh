# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.awk.lt

test_byte_order_not_number_order() {
    ext.tool.awk.lt B a; _a=$?
    ext.tool.awk.lt 10 9; _b=$?
    ext.tool.awk.lt b a; _c=$?
    ext.tool.awk.lt a a; _d=$?
    assert_eq 0 "$_a"; assert_eq 0 "$_b"; assert_eq 3 "$_c"; assert_eq 3 "$_d"
}

test_empty_and_dash_arguments() {
    ext.tool.awk.lt '' a; _a=$?
    ext.tool.awk.lt -- -a; _b=$?
    ext.tool.awk.lt a ''; _c=$?
    assert_eq 0 "$_a"; assert_eq 0 "$_b"; assert_eq 3 "$_c"
}

test_numbers_are_compared_as_strings() {
    ext.tool.awk.lt 1e2 9; _a=$?
    ext.tool.awk.lt 0x10 2; _b=$?
    assert_eq 0 "$_a"; assert_eq 0 "$_b"
}

test_status_1_without_the_tool() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.awk.lt a b; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.awk.lt a; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    assert_perf 12000 30 'ext.tool.awk.lt a b'
}
