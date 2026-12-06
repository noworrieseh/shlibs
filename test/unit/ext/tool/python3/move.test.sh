# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.move

_have() { command -v python3 >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }

test_renames_a_file_and_replaces_the_destination() {
    _have || return 0
    printf 1 > "$TEST_DIR/a"; printf 2 > "$TEST_DIR/b"
    ext.tool.python3.move "$TEST_DIR/a" "$TEST_DIR/b"; _rc=$?
    assert_eq 0 "$_rc"
    [ ! -e "$TEST_DIR/a" ] || fail "source still there"
    assert_eq 1 "$(cat "$TEST_DIR/b")"
}

test_moves_into_a_directory() {
    _have || return 0
    : > "$TEST_DIR/a"; mkdir "$TEST_DIR/d"
    ext.tool.python3.move "$TEST_DIR/a" "$TEST_DIR/d"; _rc=$?
    assert_eq 0 "$_rc"
    [ -f "$TEST_DIR/d/a" ] || fail "not in the directory"
}

test_moves_a_directory() {
    _have || return 0
    mkdir -p "$TEST_DIR/d/e"; ext.tool.python3.move "$TEST_DIR/d" "$TEST_DIR/n"
    [ -d "$TEST_DIR/n/e" ] || fail "directory not moved"
}

test_a_missing_source_is_status_3() {
    _have || return 0
    ext.tool.python3.move "$TEST_DIR/none" "$TEST_DIR/b"; _rc=$?
    assert_eq 3 "$_rc"
}

test_the_same_file_is_status_3() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.python3.move "$TEST_DIR/a" "$TEST_DIR/a"; _rc=$?
    assert_eq 3 "$_rc"
    [ -f "$TEST_DIR/a" ] || fail "file lost"
}

test_status_1_without_the_tool() {
    _none; ext.tool.python3.move a b; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.python3.move a; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    : > "$TEST_DIR/p"
    # Two python3 processes per call, so twice the one-process budget of the other ext.tool.python3 tests.
    assert_perf 120000 20 'ext.tool.python3.move "$TEST_DIR/p" "$TEST_DIR/q"; ext.tool.python3.move "$TEST_DIR/q" "$TEST_DIR/p"'
}
