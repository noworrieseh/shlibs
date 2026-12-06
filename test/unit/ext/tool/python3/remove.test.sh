# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.remove

_have() { command -v python3 >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }

test_removes_files_and_ignores_missing_paths() {
    _have || return 0
    : > "$TEST_DIR/a"; : > "$TEST_DIR/b"
    ext.tool.python3.remove "$TEST_DIR/a" "$TEST_DIR/none" "$TEST_DIR/b"; _rc=$?
    assert_eq 0 "$_rc"
    [ ! -e "$TEST_DIR/a" ] && [ ! -e "$TEST_DIR/b" ] || fail "still there"
}

test_a_directory_needs_r() {
    _have || return 0
    mkdir -p "$TEST_DIR/d/e"; : > "$TEST_DIR/d/e/f"
    ext.tool.python3.remove "$TEST_DIR/d"; _a=$?
    assert_eq 3 "$_a"; [ -d "$TEST_DIR/d" ] || fail "removed without -r"
    ext.tool.python3.remove -r "$TEST_DIR/d"; _b=$?
    assert_eq 0 "$_b"; [ ! -e "$TEST_DIR/d" ] || fail "still there"
}

test_a_symlink_is_removed_not_its_target() {
    _have || return 0
    mkdir -p "$TEST_DIR/t"; : > "$TEST_DIR/t/x"; ln -s t "$TEST_DIR/l"
    ext.tool.python3.remove -r "$TEST_DIR/l"
    [ ! -e "$TEST_DIR/l" ] && [ -f "$TEST_DIR/t/x" ] || fail "followed the link"
}

test_a_path_that_cannot_be_deleted_is_status_3() {
    _have || return 0
    [ "$(id -u)" != 0 ] || return 0
    mkdir -p "$TEST_DIR/ro"; : > "$TEST_DIR/ro/f"; chmod 555 "$TEST_DIR/ro"
    ext.tool.python3.remove "$TEST_DIR/ro/f"; _rc=$?
    chmod 755 "$TEST_DIR/ro"
    assert_eq 3 "$_rc"
}

test_status_1_without_the_tool() {
    _none; ext.tool.python3.remove a; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_no_path() {
    ext.tool.python3.remove; _a=$?; ext.tool.python3.remove -r; _b=$?
    assert_eq 2 "$_a"; assert_eq 2 "$_b"
}

test_perf() {
    _have || return 0
    assert_perf 60000 20 'ext.tool.python3.remove "$TEST_DIR/none"'
}
