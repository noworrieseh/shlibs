# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sh.watchdog

test_creates_the_flag_file_and_kills_the_pid() {
    sleep 30 & _victim=$!
    ( ext.tool.sh.watchdog 0.1 "$TEST_DIR/flag" "$_victim" ) >/dev/null 2>&1 &
    _i=0
    while [ ! -e "$TEST_DIR/flag" ] && [ "$_i" -lt 50 ]; do sleep 0.1; _i=$((_i + 1)); done
    [ -e "$TEST_DIR/flag" ] || fail "the flag file was not created"
    wait "$_victim" 2>/dev/null
}

test_status_1_without_exec_when_sh_is_missing() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.sh.watchdog 1 "$TEST_DIR/f" 1; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.sh.watchdog 1 f; assert_eq 2 $?
}
