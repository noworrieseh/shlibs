# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sleep.fraction

# _stub_sleep BODY: an executable $TEST_DIR/bin/sleep, first in PATH.  A program, not a function: in ksh93 sleep is a
# builtin, and fraction.ksh asks the program by its path.
_stub_sleep() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\necho "$1" >>"$0.args"\n%s\n' "$1" > "$TEST_DIR/bin/sleep"
    chmod +x "$TEST_DIR/bin/sleep"
}

test_the_systems_sleep_takes_a_fraction() {
    # every system the tests run on (macOS, GNU, BusyBox) takes one
    __ext_tool_sleep_frac=
    ext.tool.sleep.fraction; assert_eq 0 $?
    assert_eq 1 "$__ext_tool_sleep_frac"
}

test_status_1_for_a_sleep_of_whole_seconds_and_asked_once() {
    _stub_sleep 'case $1 in *.*) exit 1 ;; esac'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    __ext_tool_sleep_frac=
    ext.tool.sleep.fraction; _a=$?
    ext.tool.sleep.fraction; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"
    assert_eq 1 "$(grep -c . "$TEST_DIR/bin/sleep.args")" "the program is asked once per shell"
}

test_status_1_and_nothing_kept_when_sleep_is_missing() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    __ext_tool_sleep_frac=
    ext.tool.sleep.fraction; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$__ext_tool_sleep_frac"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    ext.tool.sleep.fraction
    assert_perf 100 200 'ext.tool.sleep.fraction'
}
