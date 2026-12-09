# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.proc.watchdog

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_after_the_time_it_creates_the_flag_and_kills_the_pid() {
    sleep 30 &
    _victim=$!
    t_track "$_victim"
    ( ext.proc.watchdog 0.2 "$TEST_DIR/flag" "$_victim" ) >/dev/null 2>&1 &
    _wd=$!
    t_track "$_wd"
    wait "$_wd" 2>/dev/null
    [ -e "$TEST_DIR/flag" ] || fail "no flag"
    [ ! -e "$TEST_DIR/flag.sleep" ] || fail "sleep file remains"
    wait "$_victim" 2>/dev/null; _rc=$?
    [ "$_rc" -gt 128 ] || fail "victim not killed (status $_rc)"
}

test_the_sleeps_id_is_in_the_sleep_file_while_it_waits() {
    sleep 30 &
    _victim=$!
    t_track "$_victim"
    ( ext.proc.watchdog 5 "$TEST_DIR/flag" "$_victim" ) >/dev/null 2>&1 &
    _wd=$!
    t_track "$_wd"
    _i=0
    while [ ! -s "$TEST_DIR/flag.sleep" ] && [ "$_i" -lt 600 ]; do sleep 0.05; _i=$((_i + 1)); done
    IFS= read -r _sp < "$TEST_DIR/flag.sleep"
    case $_sp in ''|*[!0123456789]*) fail "bad sleep id: $_sp" ;; esac
    kill -9 "$_wd" 2>/dev/null; kill "$_sp" "$_victim" 2>/dev/null
    wait "$_wd" "$_victim" 2>/dev/null
    [ ! -e "$TEST_DIR/flag" ] || fail "flag created for a watchdog that was stopped"
}

test_status_2_and_no_exec_for_bad_arguments() {
    ext.proc.watchdog; _a=$?
    ext.proc.watchdog x f 1; _b=$?
    ext.proc.watchdog 1 f x; _c=$?
    ext.proc.watchdog 1 f; _d=$?
    ext.proc.watchdog 1 f 1 extra; _e=$?
    assert_eq 22222 "$_a$_b$_c$_d$_e"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.proc.watchdog x f 1'
}
