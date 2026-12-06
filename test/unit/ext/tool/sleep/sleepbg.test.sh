# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sleep.sleepbg

test_pidvar_gets_the_sleeps_own_id() {
    ext.tool.sleep.sleepbg 30 _pid; _rc=$?
    assert_eq 0 "$_rc"
    assert_match "$_pid" '^[0-9]+$'
    kill "$_pid" 2>/dev/null; wait "$_pid" 2>/dev/null
}

test_status_1_when_missing() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.sleep.sleepbg 1 _pid; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.sleep.sleepbg 1; assert_eq 2 $?
}
