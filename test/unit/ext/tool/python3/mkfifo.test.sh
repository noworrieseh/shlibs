# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.mkfifo

_have() { command -v python3 >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }

test_makes_named_pipes_and_an_existing_path_is_status_3() {
    _have || return 0
    ext.tool.python3.mkfifo "$TEST_DIR/a" "$TEST_DIR/b"; _a=$?
    ext.tool.python3.mkfifo "$TEST_DIR/a"; _b=$?
    assert_eq 0 "$_a"; assert_eq 3 "$_b"
    [ -p "$TEST_DIR/a" ] && [ -p "$TEST_DIR/b" ] || fail "not pipes"
}

test_status_1_without_the_tool() {
    _none; ext.tool.python3.mkfifo a; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_no_path() {
    ext.tool.python3.mkfifo; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    assert_perf 60000 20 'ext.tool.python3.mkfifo "$TEST_DIR/p"; rm -f "$TEST_DIR/p"'
}
