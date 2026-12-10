# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.proc.sleepbg

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_the_id_is_the_sleeps_own() {
    ext.proc.sleepbg 30 _pid; _rc=$?
    assert_eq 0 "$_rc"
    t_track "$_pid"
    case $_pid in ''|*[!0123456789]*) fail "not an id: $_pid" ;; esac
    _c=$(ps -p "$_pid" -o comm= | tr -d ' ')
    case $_c in *sleep) ;; *) fail "process $_pid is $_c, not sleep" ;; esac
    kill "$_pid"
    wait "$_pid" 2>/dev/null
}

test_wait_collects_a_short_sleep() {
    ext.proc.sleepbg 0.05 _pid
    wait "$_pid"; _rc=$?
    assert_eq 0 "$_rc"
}

# a sleep program of whole seconds only (all POSIX requires), no perl or python3: rounded up, never down
test_rounded_up_when_no_tool_takes_the_fraction() {
    _stub_tool sleep 'echo "$1" >>"$0.args"; case $1 in *.*) exit 1 ;; esac'
    _p=$PATH; PATH=$TEST_DIR/bin
    __ext_tool_sleep_frac=
    ext.proc.sleepbg 0.25 _pid; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    wait "$_pid"
    assert_eq '0.001 1' "$(tr '\n' ' ' <"$TEST_DIR/bin/sleep.args" | sed 's/ $//')" "the question, then 1 second"
}

test_status_2_and_no_process_for_bad_arguments() {
    _stub_tool sleep 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.proc.sleepbg; _a=$?
    ext.proc.sleepbg 1; _b=$?
    ext.proc.sleepbg 1 1bad; _c=$?
    ext.proc.sleepbg abc v; _d=$?
    ext.proc.sleepbg '' v; _e=$?
    ext.proc.sleepbg 1 v extra; _f=$?
    PATH=$_p
    assert_eq 222222 "$_a$_b$_c$_d$_e$_f"
    ! _ran sleep || fail "sleep was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.proc.sleepbg 0 t; wait "$t"'
}
