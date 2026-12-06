# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.sort

_have() { command -v python3 >/dev/null 2>&1; }

test_byte_order_with_a_newline_added_to_the_last_line() {
    _have || return 0
    _o=$(printf 'b\nB\na' | ext.tool.python3.sort)
    assert_eq "$(printf 'B\na\nb')" "$_o"
}

test_empty_input_gives_nothing() {
    _have || return 0
    _o=$(ext.tool.python3.sort </dev/null)
    assert_eq '' "$_o"
}

test_status_1_without_the_tool() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.python3.sort </dev/null; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_perf() {
    _have || return 0
    assert_perf 40000 20 'printf "b\na\n" | ext.tool.python3.sort >/dev/null'
}
