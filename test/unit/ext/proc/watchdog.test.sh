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

test_s_sends_that_signal_to_every_pid() {
    sh -c 'trap "" TERM; exec sleep 30' ignores-term &
    _a=$!
    sleep 30 &
    _b=$!
    t_track "$_a" "$_b"
    ( ext.proc.watchdog -s KILL 0.1 "$TEST_DIR/flag" "$_a" "$_b" ) >/dev/null 2>&1 &
    _wd=$!
    t_track "$_wd"
    wait "$_wd" 2>/dev/null
    [ -e "$TEST_DIR/flag" ] || fail "no flag"
    wait "$_a" 2>/dev/null; _ra=$?
    wait "$_b" 2>/dev/null; _rb=$?
    # ksh93 says 256+N for a job killed by signal N, the others 128+N
    case $_ra:$_rb in 137:137|265:265) ;; *) fail "want both KILLed: $_ra $_rb" ;; esac
}

# -p: the shell that started the watchdog is signalled, which is how a subshell (whose $$ is the top shell's) gets one
test_p_signals_the_shell_that_started_it() {
    (
        trap 'exit 7' USR1
        ( ext.proc.watchdog -s USR1 -p 0.1 "$TEST_DIR/flag" ) >/dev/null 2>&1 &
        _wd=$!
        t_track "$_wd"
        sleep 10 & _s=$!
        while kill -0 "$_s" 2>/dev/null; do wait "$_s"; done
        exit 0
    )
    assert_eq 7 $? "the subshell got USR1 (0: it waited out its sleep)"
}

# -r: SIGNAL again every INTERVAL, until the watchdog is stopped or the target is gone
test_r_sends_the_signal_again() {
    (
        _n=0
        trap '_n=$((_n + 1)); [ "$_n" -lt 3 ] || exit 3' USR1
        ( ext.proc.watchdog -s USR1 -r 0.05 -p 0.05 "$TEST_DIR/flag" ) >/dev/null 2>&1 &
        _wd=$!
        t_track "$_wd"
        sleep 10 & _s=$!
        while kill -0 "$_s" 2>/dev/null; do wait "$_s"; done
        exit 0
    )
    assert_eq 3 $? "three USR1s (0: it waited out its sleep)"
}

# -l: the flag is a line written to a FIFO held open, which wakes a reader blocked on it (ext.tool.sh.listen's bound)
test_l_writes_a_line_to_a_fifo_flag() {
    mkfifo "$TEST_DIR/latch"
    exec 8<>"$TEST_DIR/latch"
    sleep 30 & _p=$!
    t_track "$_p"
    ( ext.proc.watchdog -l 0.1 "$TEST_DIR/latch" "$_p" ) >/dev/null 2>&1 &
    _wd=$!
    t_track "$_wd"
    IFS= read -r _l <&8; _rc=$?
    wait "$_wd" 2>/dev/null; wait "$_p" 2>/dev/null; _rp=$?
    exec 8>&-
    assert_eq 0 "$_rc" "a line came"
    assert_eq '' "$_l" "an empty one"
    case $_rp in 143|271) ;; *) fail "the pid was not TERMed: $_rp" ;; esac
}

_watchdog_bad_status() { ( ext.proc.watchdog "$@" ); }

test_status_2_for_bad_arguments() {
    _watchdog_bad_status; _a=$?
    _watchdog_bad_status x f 1; _b=$?
    _watchdog_bad_status 1 f x; _c=$?
    _watchdog_bad_status 1 f; _d=$?
    _watchdog_bad_status 1 f 1 extra; _e=$?
    _watchdog_bad_status -s term 1 f 1; _f=$?
    _watchdog_bad_status -s; _g=$?
    _watchdog_bad_status -s KILL 1 f; _h=$?
    _watchdog_bad_status -r x 1 f 1; _i=$?
    _watchdog_bad_status -r; _j=$?
    _watchdog_bad_status -p 1; _k=$?
    assert_eq 22222222222 "$_a$_b$_c$_d$_e$_f$_g$_h$_i$_j$_k"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 '( ext.proc.watchdog x f 1 )'
}
