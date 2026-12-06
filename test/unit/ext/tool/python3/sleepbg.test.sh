# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.sleepbg

_have() { command -v python3 >/dev/null 2>&1; }

test_the_pid_is_the_waiting_process_and_can_be_killed() {
    _have || return 0
    ext.tool.python3.sleepbg 30 _pid; _rc=$?
    assert_eq 0 "$_rc"
    kill -0 "$_pid" 2>/dev/null || fail "no such process: $_pid"
    kill "$_pid"; wait "$_pid" 2>/dev/null
    kill -0 "$_pid" 2>/dev/null && fail "still running"
    return 0
}

test_status_1_without_the_tool() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.python3.sleepbg 1 _pid; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.python3.sleepbg 1; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    assert_perf 60000 20 'ext.tool.python3.sleepbg 0 _pid; wait "$_pid" 2>/dev/null; true'
}
