# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sort.sort

test_byte_order() {
    _o=$(printf 'b\nB\na\n' | ext.tool.sort.sort)
    _e=$(printf 'B\na\nb')
    assert_eq "$_e" "$_o"
}

test_missing_sort_is_status_1() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.sort.sort </dev/null; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_perf() {
    assert_perf 12000 30 'printf "b\na\n" | ext.tool.sort.sort >/dev/null'
}
