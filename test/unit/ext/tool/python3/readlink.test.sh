# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.readlink

_have() { command -v python3 >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }

test_where_a_link_points() {
    _have || return 0
    ln -s target "$TEST_DIR/l"
    ext.tool.python3.readlink "$TEST_DIR/l" _o; _rc=$?
    assert_eq 0 "$_rc"; assert_eq target "$_o"
}

test_not_a_link_and_no_such_path_are_status_3() {
    _have || return 0
    : > "$TEST_DIR/f"; _o=stale
    ext.tool.python3.readlink "$TEST_DIR/f" _o; _a=$?
    ext.tool.python3.readlink "$TEST_DIR/none" _o; _b=$?
    assert_eq 3 "$_a"; assert_eq 3 "$_b"; assert_eq '' "$_o"
}

test_f_follows_every_link() {
    _have || return 0
    mkdir "$TEST_DIR/d"; : > "$TEST_DIR/d/f"; ln -s d "$TEST_DIR/l"
    ext.tool.python3.readlink -f "$TEST_DIR/l/f" _o; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq "$(cd "$TEST_DIR/d" && pwd -P)/f" "$_o"
}

test_f_of_a_missing_path_is_status_1() {
    _have || return 0
    ext.tool.python3.readlink -f "$TEST_DIR/none" _o; _rc=$?
    assert_eq 1 "$_rc"
}

test_status_1_without_the_tool_and_outvar_cleared() {
    _none; _o=stale; ext.tool.python3.readlink a _o; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.python3.readlink a; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    ln -s x "$TEST_DIR/pl"
    assert_perf 60000 20 'ext.tool.python3.readlink "$TEST_DIR/pl" _o'
}
