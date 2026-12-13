# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.start
# import: proc.wait
# import: proc.latch
# import: ext.proc.watchdog
# import: proc.gone
# import: fs.file.tmpdir
. "$TEST_ROOT/test/unit/proc/_helpers.sh"

test_the_status_of_a_command() {
    proc.start h sh -c 'exit 5'
    proc.wait "$h" st; _rc=$?
    assert_eq 0 "$_rc"; assert_eq 5 "$st"
}

test_without_statusvar_the_status_is_printed() {
    proc.start h sh -c 'exit 4'
    run 'proc.wait "$h"'
    assert_eq 0 "$RC"; assert_eq 4 "$OUTL"
}

test_a_process_ended_by_a_signal_is_128_plus_n_in_every_shell() {
    proc.start h sleep 30
    t_track "$h"
    kill -KILL "$h"
    proc.wait "$h" st
    assert_eq 137 "$st"
}

# The wait is cut short by a signal this shell traps; the process goes on, and its own status is what proc.wait gives.  The
# child (an exec'd sh, so its parent is this shell) sends the signal, then waits on a latch that the trap releases.  If the
# signal comes before the wait has begun, the trap runs first and the test still holds (it then does not show the cut).
test_a_trapped_signal_does_not_end_the_wait_early() {
    proc.latch.hold "$TEST_DIR/go" _go
    trap 'proc.latch.release "$TEST_DIR/go"' USR1
    proc.start h sh -c 'kill -USR1 "$PPID"; read -r _ <"$1"; exit 4' x "$TEST_DIR/go"
    t_track "$h"
    proc.wait "$h" st; _rc=$?
    trap - USR1
    proc.latch.drop "$_go"
    assert_eq 0 "$_rc"; assert_eq 4 "$st"
}

# The child ends while the trap runs: the trap waits until it is gone, so the shell has reaped it by the time the interrupted
# wait returns, with the signal's status (128+N).  The child's own status is still what proc.wait gives.  If the signal
# comes before the wait has begun, the trap runs first and the test still holds (it then does not show the cut).
_gone_trap() { [ -z "${h-}" ] || proc.gone "$h" 10; }

test_a_child_that_ends_while_the_trap_runs_gives_its_own_status() {
    skip_on ksh "ksh93 can lose the status of a child that ended while a trap ran (wait answers 127 for it)" && return 0
    h=
    trap '_gone_trap' USR1
    proc.start h sh -c 'kill -USR1 "$PPID"; exit 4'
    t_track "$h"
    proc.wait "$h" st; _rc=$?
    trap - USR1
    assert_eq 0 "$_rc"; assert_eq 4 "$st"
}

test_a_process_that_is_not_this_shells_child_is_status_2() {
    h=$(proc.start h sleep 30 >/dev/null; printf '%s\n' "$h")
    t_track "$h"
    proc.wait "$h" st; _rc=$?
    kill "$h" 2>/dev/null
    assert_eq 2 "$_rc"
}

test_status_2_for_bad_arguments() {
    proc.wait; _a=$?
    proc.wait x; _b=$?
    proc.wait 0; _c=$?
    proc.wait 1 1bad; _d=$?
    proc.wait 1 v extra; _e=$?
    assert_eq 22222 "$_a$_b$_c$_d$_e"
}

# ---- -t: a time limit -------------------------------------------------------

# _usr2_trap VAR: the SIGUSR2 line of this shell's traps (empty when none), read with `trap >FILE`
_usr2_trap() {
    trap >"$TEST_DIR/traps"
    _ut=
    while IFS= read -r _l; do case $_l in *USR2*) _ut=$_l ;; esac; done <"$TEST_DIR/traps"
    eval "$1=\$_ut"
}

test_t_a_process_that_ends_first_gives_its_status() {
    proc.start h sh -c 'exit 4'
    proc.wait -t 10 "$h" st; assert_eq 0 $?
    assert_eq 4 "$st"
}

# The same with a time limit: the wait is cut short by the script's own trapped signal, not by the timer.  The child holds its
# signal back until the timer is running (its wait.HANDLE.sleep file), so the signal comes while the wait is blocked.
test_t_a_child_that_ends_while_a_trap_runs_gives_its_own_status() {
    skip_on ksh "ksh93 can lose the status of a child that ended while a trap ran (wait answers 127 for it)" && return 0
    h=
    fs.file.tmpdir shlibs-proc _td
    proc.latch.hold "$TEST_DIR/go" _go
    trap '_gone_trap' USR1
    proc.start h sh -c 'read -r _ <"$1"; kill -USR1 "$PPID"; exit 4' x "$TEST_DIR/go"
    t_track "$h"
    ( proc.until -t 10 test -f "$_td/wait.$h.sleep" && proc.latch.release "$TEST_DIR/go" ) &
    _helper=$!
    t_track "$_helper"
    proc.wait -t 10 "$h" st; _rc=$?
    trap - USR1
    proc.wait "$_helper"
    proc.latch.drop "$_go"
    assert_eq 0 "$_rc"; assert_eq 4 "$st"
}

test_t_the_time_runs_out_and_the_process_is_left_running() {
    proc.start h sleep 30
    t_track "$h"
    st=untouched
    proc.wait -t 0.2 "$h" st; assert_eq 1 $? "the time ran out"
    assert_ok "kill -0 $h" "still running"
    assert_eq untouched "$st"
    proc.wait -t 0.1 "$h"; assert_eq 1 $? "and again"
    kill "$h"; proc.wait "$h" st
    assert_eq 143 "$st" "then waited for as usual"
}

test_t_the_scripts_own_usr2_trap_is_put_back() {
    trap '_got=1' USR2
    _usr2_trap before
    proc.start h sleep 30; t_track "$h"
    proc.wait -t 0.1 "$h"
    _usr2_trap after
    trap - USR2
    proc.wait -t 0.1 "$h"
    _usr2_trap none
    kill "$h"; proc.wait "$h"
    assert_contains "$before" '_got=1'
    assert_eq "$before" "$after" "the same trap"
    assert_eq '' "$none" "no trap where there was none"
}

test_t_0_only_looks() {
    proc.start h sleep 30; t_track "$h"
    proc.wait -t 0 "$h"; assert_eq 1 $? "running"
    kill "$h"
    proc.gone "$h" 10 || fail 'it did not end'
    proc.wait -t 0 "$h" st; assert_eq 0 $? "ended, not yet waited for"
    assert_eq 143 "$st"
}

test_t_in_a_subshell() {
    ( proc.start h sleep 30; proc.wait -t 0.1 "$h"; _r=$?; kill "$h"; proc.wait "$h"; exit "$_r" )
    assert_eq 1 $? "the timer signals the subshell, not the shell that started it"
}

test_t_leaves_no_files() {
    proc.start h sleep 30; t_track "$h"
    proc.wait -t 0.1 "$h"
    proc.start h2 true; proc.wait -t 5 "$h2"
    kill "$h"; proc.wait "$h"
    fs.file.tmpdir shlibs-proc _d
    assert_eq '' "$(ls "$_d" | grep '^wait\.')"
}

test_t_a_process_that_is_not_this_shells_child_is_status_2() {
    h=$(proc.start h sleep 30 >/dev/null; printf '%s\n' "$h")
    t_track "$h"
    proc.wait -t 5 "$h" st; _rc=$?
    kill "$h" 2>/dev/null
    assert_eq 2 "$_rc"
}

test_t_status_2_for_bad_arguments() {
    proc.wait -t; _a=$?
    proc.wait -t 1; _b=$?
    proc.wait -t x 1; _c=$?
    proc.wait -t 1 x; _d=$?
    proc.wait -t 1 1 1bad; _e=$?
    proc.wait -t 1 1 v extra; _f=$?
    assert_eq 222222 "$_a$_b$_c$_d$_e$_f"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    proc.start h true
    proc.wait "$h" _st
    # a process already waited for: no process, one wait builtin (ksh93's takes about 1.2 ms for a pid it has reaped)
    case $TEST_SHELL in
        ksh) assert_perf 5000 100 'proc.wait "$h" s' ;;
        *) assert_perf 500 200 'proc.wait "$h" s' ;;
    esac
    # -t: the timer (a sh and its sleep) started, the process waited for, the timer stopped, the traps saved and put back
    assert_perf 40000 10 'proc.start h true; proc.wait -t 5 "$h" s'
}
