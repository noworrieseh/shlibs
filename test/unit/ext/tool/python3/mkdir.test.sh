# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.mkdir

_have() { command -v python3 >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }

test_makes_a_directory_and_an_existing_one_is_status_3() {
    _have || return 0
    ext.tool.python3.mkdir "$TEST_DIR/a"; _a=$?
    ext.tool.python3.mkdir "$TEST_DIR/a"; _b=$?
    assert_eq 0 "$_a"; assert_eq 3 "$_b"
    [ -d "$TEST_DIR/a" ] || fail "not made"
}

test_p_makes_parents_and_ignores_an_existing_directory() {
    _have || return 0
    ext.tool.python3.mkdir -p "$TEST_DIR/a/b/c/"; _a=$?
    ext.tool.python3.mkdir -p "$TEST_DIR/a/b"; _b=$?
    assert_eq 0 "$_a"; assert_eq 0 "$_b"
    [ -d "$TEST_DIR/a/b/c" ] || fail "not made"
}

test_p_over_a_file_is_status_3() {
    _have || return 0
    : > "$TEST_DIR/f"
    ext.tool.python3.mkdir -p "$TEST_DIR/f"; _rc=$?
    assert_eq 3 "$_rc"
}

test_m_sets_exactly_the_mode() {
    _have || return 0
    (umask 077; ext.tool.python3.mkdir -m 755 "$TEST_DIR/m"); _rc=$?
    assert_eq 0 "$_rc"
    case $(ls -ld "$TEST_DIR/m") in drwxr-xr-x*) ;; *) fail "mode: $(ls -ld "$TEST_DIR/m")" ;; esac
}

test_every_directory_is_tried() {
    _have || return 0
    ext.tool.python3.mkdir "$TEST_DIR/none/x" "$TEST_DIR/ok"; _rc=$?
    assert_eq 3 "$_rc"; [ -d "$TEST_DIR/ok" ] || fail "second not made"
}

test_a_symbolic_mode_is_status_1() {
    _have || return 0
    ext.tool.python3.mkdir -m u=rwx "$TEST_DIR/s"; _rc=$?
    assert_eq 1 "$_rc"; [ ! -e "$TEST_DIR/s" ] || fail "made"
}

test_status_1_without_the_tool() {
    _none; ext.tool.python3.mkdir a; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_no_directory() {
    ext.tool.python3.mkdir; _a=$?; ext.tool.python3.mkdir -p; _b=$?
    assert_eq 2 "$_a"; assert_eq 2 "$_b"
}

test_perf() {
    _have || return 0
    assert_perf 60000 20 'ext.tool.python3.mkdir -p "$TEST_DIR/p"'
}
