# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sh.watchdog

test_creates_the_flag_file_and_kills_the_pid() {
    sleep 30 & _victim=$!
    t_track "$_victim"
    ( ext.tool.sh.watchdog 0.1 "$TEST_DIR/flag" "$_victim" ) >/dev/null 2>&1 &
    _wd=$!
    t_track "$_wd"
    wait "$_wd" 2>/dev/null
    [ -e "$TEST_DIR/flag" ] || fail "the flag file was not created"
    wait "$_victim" 2>/dev/null; _rc=$?
    [ "$_rc" -gt 128 ] || fail "victim not killed (status $_rc)"
}

test_s_and_several_pids() {
    sleep 30 & _a=$!
    sleep 30 & _b=$!
    t_track "$_a" "$_b"
    ( ext.tool.sh.watchdog -s KILL 0.1 "$TEST_DIR/flag" "$_a" "$_b" ) >/dev/null 2>&1 &
    _wd=$!
    t_track "$_wd"
    wait "$_wd" 2>/dev/null
    wait "$_a" 2>/dev/null; _ra=$?
    wait "$_b" 2>/dev/null; _rb=$?
    case $_ra:$_rb in 137:137|265:265) ;; *) fail "want both KILLed: $_ra $_rb" ;; esac
}

test_status_1_without_exec_when_sh_is_missing() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.sh.watchdog 1 "$TEST_DIR/f" 1; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.sh.watchdog 1 f; _a=$?
    ext.tool.sh.watchdog -s; _b=$?
    ext.tool.sh.watchdog -s KILL 1 f; _c=$?
    assert_eq 222 "$_a$_b$_c"
}
