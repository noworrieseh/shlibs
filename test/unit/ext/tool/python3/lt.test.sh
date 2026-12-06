# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.lt

_have() { command -v python3 >/dev/null 2>&1; }

test_byte_order_not_number_order() {
    _have || return 0
    ext.tool.python3.lt B a; _a=$?
    ext.tool.python3.lt 10 9; _b=$?
    ext.tool.python3.lt b a; _c=$?
    ext.tool.python3.lt a a; _d=$?
    assert_eq 0 "$_a"; assert_eq 0 "$_b"; assert_eq 3 "$_c"; assert_eq 3 "$_d"
}

test_empty_and_dash_arguments() {
    _have || return 0
    ext.tool.python3.lt '' a; _a=$?
    ext.tool.python3.lt -- -a; _b=$?
    ext.tool.python3.lt a ''; _c=$?
    assert_eq 0 "$_a"; assert_eq 0 "$_b"; assert_eq 3 "$_c"
}

test_status_1_without_the_tool() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.python3.lt a b; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.python3.lt a; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    assert_perf 40000 20 'ext.tool.python3.lt a b'
}
