# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.cat

_have() { command -v python3 >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }

test_prints_the_files_in_order_binary_safe() {
    _have || return 0
    printf 'a\000b' > "$TEST_DIR/a"; printf 'c' > "$TEST_DIR/b"
    ext.tool.python3.cat "$TEST_DIR/a" "$TEST_DIR/b" > "$TEST_DIR/out"; _rc=$?
    assert_eq 0 "$_rc"
    printf 'a\000bc' | cmp -s - "$TEST_DIR/out" || fail "bytes differ"
}

test_dash_is_standard_input() {
    _have || return 0
    _o=$(printf 'in' | ext.tool.python3.cat -)
    assert_eq in "$_o"
}

test_a_missing_file_is_status_3_and_the_others_are_printed() {
    _have || return 0
    printf 'a' > "$TEST_DIR/a"
    _o=$(ext.tool.python3.cat "$TEST_DIR/none" "$TEST_DIR/a"; echo "rc=$?")
    assert_eq "arc=3" "$_o"
}

test_x_replaces_the_subshell() {
    _have || return 0
    printf 'x' > "$TEST_DIR/a"
    _o=$( ( ext.tool.python3.cat -x "$TEST_DIR/a"; echo after ) )
    assert_eq x "$_o"
}

test_status_1_without_the_tool() {
    _none; ext.tool.python3.cat a; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_no_file() {
    ext.tool.python3.cat; _a=$?; ext.tool.python3.cat -x; _b=$?
    assert_eq 2 "$_a"; assert_eq 2 "$_b"
}

test_perf() {
    _have || return 0
    printf x > "$TEST_DIR/p"
    assert_perf 60000 20 'ext.tool.python3.cat "$TEST_DIR/p" >/dev/null'
}
