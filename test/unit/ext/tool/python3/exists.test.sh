# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.exists

_have() { command -v python3 >/dev/null 2>&1; }

test_this_shell_exists() {
    _have || return 0
    ext.tool.python3.exists $$; _rc=$?
    assert_eq 0 "$_rc"
}

test_init_exists_although_it_is_not_ours() {
    _have || return 0
    ext.tool.python3.exists 1; _rc=$?
    assert_eq 0 "$_rc"
}

test_a_finished_process_is_status_3() {
    _have || return 0
    true & _pid=$!; wait "$_pid"
    ext.tool.python3.exists "$_pid"; _rc=$?
    assert_eq 3 "$_rc"
}

test_status_1_without_the_tool() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.python3.exists $$; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.python3.exists; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    assert_perf 40000 20 'ext.tool.python3.exists $$'
}
