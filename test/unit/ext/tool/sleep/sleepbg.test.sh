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

# a sleep of whole seconds only: a fraction is status 1 and nothing is started (a refused `sleep 0.25 &` would end at
# once, a time limit of none)
test_a_fraction_its_sleep_does_not_take_is_status_1_and_starts_nothing() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\necho "$1" >>"$0.args"\ncase $1 in *.*) exit 1 ;; esac\n' > "$TEST_DIR/bin/sleep"
    chmod +x "$TEST_DIR/bin/sleep"
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    __ext_tool_sleep_frac=
    _pid=
    ext.tool.sleep.sleepbg 0.25 _pid; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$_pid"
    assert_eq 0.001 "$(cat "$TEST_DIR/bin/sleep.args")" "only the question was run"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.sleep.sleepbg 1; assert_eq 2 $?
}
