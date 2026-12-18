# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# Shared by the proc tests (sourced: . "$TEST_ROOT/test/unit/proc/_helpers.sh").  No test waits for another process by
# sleeping: a process that has to be ready first says so on a latch this shell holds (_ready_hold / _ready_wait).

# _ready_hold: hold the latch $TEST_DIR/ready (fd in _ready); pass "$TEST_DIR/ready" to the process that will release it
_ready_hold() {
    proc.latch.hold "$TEST_DIR/ready" _ready || fail "cannot hold $TEST_DIR/ready"
}
# _ready_wait: wait for that release
_ready_wait() {
    proc.latch.wait "$_ready" || fail "the ready latch was not released"
}


# _zombie_hold: make a zombie, _zombie, under a parent _zombie_parent that never waits for it (sleep); see
# test/unit/ext/proc/state.test.sh for the steps.  _zombie_end ends the parent, after which the system reaps the zombie.
_zombie_hold() {
    proc.latch.hold "$TEST_DIR/zid" _zid
    proc.latch.hold "$TEST_DIR/zgo" _zgo
    sh -c '( read -r _ <"$2" ) & printf "%s\n" "$!" >"$1"; exec sleep 30' zombie-parent "$TEST_DIR/zid" "$TEST_DIR/zgo" &
    _zombie_parent=$!
    t_track "$_zombie_parent"
    IFS= read -r _zombie <&"$_zid"
    proc.until _comm_is "$_zombie_parent" sleep || fail "the parent did not exec sleep"
    proc.latch.release "$TEST_DIR/zgo"
    proc.until _state_is "$_zombie" Z || fail "no zombie"
}
_zombie_end() {
    kill "$_zombie_parent" 2>/dev/null
    wait "$_zombie_parent" 2>/dev/null
    proc.latch.drop "$_zid"; proc.latch.drop "$_zgo"
}

# _tokens PATH FD: the number of tokens in the semaphore PATH, whose owner's descriptor is FD, in _n, without blocking: a
# marker line goes in after them, and lines are read up to it.  The tokens are taken; _tokens_back puts _n of them back.
_tokens() {
    printf 'M\n' >&"$2"
    _n=0
    while IFS= read -r _l <&"$2"; do
        [ "$_l" != M ] || break
        _n=$((_n + 1))
    done
}
_tokens_back() {
    _i=0
    while [ "$_i" -lt "$_n" ]; do printf '\n' >&"$2"; _i=$((_i + 1)); done
}

# _dead_pid: a process id that has just ended (a child, waited for), in _dead
_dead_pid() {
    sh -c 'exit 0' &
    _dead=$!
    wait "$_dead"
}

# _term_ends WAITER: send TERM to WAITER, a background subshell blocked in a read whose trap exits 5, and set _rc to its
# status.  dash and bash 3.2 can miss a TERM that comes in the instant their read starts (the shell checks for signals, then
# blocks in read(); measured about once in 300 tries, 2026-12-09): the trap then waits for the read to return.  So a
# watchdog sends a second TERM after 5 s, which a blocked read does see; that is allowed in those two shells (noted) and a
# failure in the others.  A second watchdog KILLs WAITER after 15 s (status 137), so nothing hangs.  The caller imports
# ext.proc.watchdog.
_term_ends() {
    # redirections inside the subshell, not on it: see proc.start (ksh93 93u+m)
    ( exec >/dev/null 2>&1; ext.proc.watchdog -s TERM 5 "$TEST_DIR/again" "$1" ) &
    __te_1=$!
    ( exec >/dev/null 2>&1; ext.proc.watchdog -s KILL 15 "$TEST_DIR/flag" "$1" ) &
    __te_2=$!
    t_track "$__te_1"; t_track "$__te_2"
    kill -TERM "$1"
    wait "$1"; _rc=$?
    __te_stop "$__te_1" "$TEST_DIR/again"
    __te_stop "$__te_2" "$TEST_DIR/flag"
    if [ -f "$TEST_DIR/again" ]; then
        case $TEST_SHELL in
            dash|bash3) note "the first TERM came as the read started; the second ended it" ;;
            *) fail "the first TERM did not end the wait" ;;
        esac
    fi
}
__te_stop() {  # PID FLAGFILE: end a watchdog and its sleep
    kill -KILL "$1" 2>/dev/null; wait "$1" 2>/dev/null
    [ ! -f "$2.sleep" ] || kill "$(cat "$2.sleep")" 2>/dev/null
}

# Conditions for proc.until (what no process announces; a function, since proc.until runs a command):
# _comm_is PID NAME: PID's program is NAME (or a path ending in /NAME), as after it has exec'd NAME (ext.proc.comm)
_comm_is() {
    case $(ext.proc.comm "$1") in "$2"|*/"$2") return 0 ;; esac
    return 1
}
# _state_is PID STATE: ext.proc.state says STATE (Z: a zombie has formed)
_state_is() { [ "$(ext.proc.state "$1")" = "$2" ]; }
# _none_running COMMANDLINE: no process on the host has exactly this command line (ps lists the whole host: give the
# process an argument of this run's own)
_none_running() { ! ps -ax -o command= | grep -qxF "$1"; }
