# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.text.sort

test_sorts_in_byte_order() {
    _o=$(printf 'b\nB\na\n' | ext.text.sort)
    _e=$(printf 'B\na\nb')
    assert_eq "$_e" "$_o"
}

test_no_tool_is_status_3() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.text.sort </dev/null; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"
}

test_perf() {
    assert_perf 12000 30 'printf "b\na\n" | ext.text.sort >/dev/null'
}
