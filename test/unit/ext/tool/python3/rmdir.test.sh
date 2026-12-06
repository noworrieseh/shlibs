# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.rmdir

_have() { command -v python3 >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }

test_removes_empty_directories_and_tries_all() {
    _have || return 0
    mkdir "$TEST_DIR/a" "$TEST_DIR/b"
    ext.tool.python3.rmdir "$TEST_DIR/a" "$TEST_DIR/none" "$TEST_DIR/b"; _rc=$?
    assert_eq 3 "$_rc"
    [ ! -e "$TEST_DIR/a" ] && [ ! -e "$TEST_DIR/b" ] || fail "not all removed"
}

test_a_directory_with_something_in_it_is_status_3() {
    _have || return 0
    mkdir "$TEST_DIR/a"; : > "$TEST_DIR/a/f"
    ext.tool.python3.rmdir "$TEST_DIR/a"; _rc=$?
    assert_eq 3 "$_rc"
}

test_status_1_without_the_tool() {
    _none; ext.tool.python3.rmdir a; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_no_directory() {
    ext.tool.python3.rmdir; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    assert_perf 60000 20 'ext.tool.python3.rmdir "$TEST_DIR/none"'
}
