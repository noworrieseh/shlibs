# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.proc.supervise
# import: proc.latch.release
# import: proc.until

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_runs_the_command_on_the_fifos_and_records_child_and_status() {
    mkfifo "$TEST_DIR/p.in" "$TEST_DIR/p.out"
    ( ext.proc.supervise "$TEST_DIR/p" "$$" cat ) </dev/null >/dev/null 2>&1 &
    _sv=$!
    t_track "$_sv"
    exec 8>"$TEST_DIR/p.in"
    exec 9<"$TEST_DIR/p.out"
    printf 'hello\n' >&8
    IFS= read -r _l <&9
    exec 8>&-
    exec 9<&-
    assert_eq hello "$_l"
    wait "$_sv" 2>/dev/null; _rc=$?
    assert_eq 0 "$_rc"
    IFS= read -r _st < "$TEST_DIR/p.status"
    assert_eq 0 "$_st"
    IFS= read -r _ch < "$TEST_DIR/p.child"
    case $_ch in ''|*[!0123456789]*) fail "bad child id: $_ch" ;; esac
}

# PREFIX.child is complete as soon as both FIFO opens return, and names COMMAND itself (it used to be
# written after the fork, so a reader right after the opens could find it missing or empty)
test_the_child_file_is_ready_when_the_fifos_open() {
    mkfifo "$TEST_DIR/r.in" "$TEST_DIR/r.out"
    ( ext.proc.supervise "$TEST_DIR/r" "$$" cat ) </dev/null >/dev/null 2>&1 &
    _sv=$!
    t_track "$_sv"
    exec 8>"$TEST_DIR/r.in"
    exec 9<"$TEST_DIR/r.out"
    _ch=
    IFS= read -r _ch < "$TEST_DIR/r.child"
    case $_ch in ''|*[!0123456789]*) fail "no child id at once: '$_ch'" ;; esac
    _cmd=$(ps -o command= -p "$_ch" 2>/dev/null)
    assert_eq cat "$_cmd" "the id is the command's"
    exec 8>&-
    exec 9<&-
    wait "$_sv" 2>/dev/null
    assert_rc 1 "[ -e '$TEST_DIR/r.status.t' ]" "the status was renamed into place"
}

# A command that exits at once, with PREFIX.ack as net.tcp.helper.open uses it: the supervisor does not
# exit (SIGCHLD) while this shell could still be in its open of q.out, which bash 5 would restart and
# wait in for good; it waits for the line written once both opens are done.
test_the_commands_exit_status_is_recorded() {
    mkfifo "$TEST_DIR/q.in" "$TEST_DIR/q.out" "$TEST_DIR/q.ack"
    ( ext.proc.supervise "$TEST_DIR/q" "$$" sh -c 'exit 3' ) </dev/null >/dev/null 2>&1 &
    _sv=$!
    t_track "$_sv"
    # the supervisor opens the fifos for the command before it runs: meet it on both ends
    exec 8>"$TEST_DIR/q.in"
    exec 9<"$TEST_DIR/q.out"
    proc.latch.release "$TEST_DIR/q.ack"
    exec 8>&-
    exec 9<&-
    wait "$_sv" 2>/dev/null; _rc=$?
    assert_eq 3 "$_rc"
    IFS= read -r _st < "$TEST_DIR/q.status"
    assert_eq 3 "$_st"
}

# _running PID: a process that has not exited (kill -0 also succeeds for a child not yet waited for)
_running() { case $(ps -o stat= -p "$1" 2>/dev/null) in Z*|'') return 1 ;; esac; }

# With PREFIX.ack the supervisor outlives its command until the caller's line: after the command has
# ended and the status is written, it is still running, and it exits with the status once the line comes.
test_with_ack_it_waits_for_the_callers_line() {
    mkfifo "$TEST_DIR/a.in" "$TEST_DIR/a.out" "$TEST_DIR/a.ack"
    ( ext.proc.supervise "$TEST_DIR/a" "$$" sh -c 'exit 4' ) </dev/null >/dev/null 2>&1 &
    _sv=$!
    t_track "$_sv"
    exec 8>"$TEST_DIR/a.in"
    exec 9<"$TEST_DIR/a.out"
    exec 8>&-
    exec 9<&-
    proc.until [ -s "$TEST_DIR/a.status" ] || fail "no status"
    _running "$_sv" || fail "the supervisor exited before the caller's line"
    proc.latch.release "$TEST_DIR/a.ack"
    wait "$_sv" 2>/dev/null; _rc=$?
    assert_eq 4 "$_rc"
}

# ...and a supervisor whose caller is gone does not wait for the line: SCRIPTPID is a process that ends
test_with_ack_it_does_not_wait_for_a_caller_that_is_gone() {
    mkfifo "$TEST_DIR/g.in" "$TEST_DIR/g.out" "$TEST_DIR/g.ack"
    sleep 30 & _caller=$!
    t_track "$_caller"
    ( ext.proc.supervise "$TEST_DIR/g" "$_caller" sh -c 'exit 5' ) </dev/null >/dev/null 2>&1 &
    _sv=$!
    t_track "$_sv"
    exec 8>"$TEST_DIR/g.in"
    exec 9<"$TEST_DIR/g.out"
    exec 8>&-
    exec 9<&-
    # Let COMMAND exit before the watcher sees the caller disappear; this test
    # covers the acknowledgement, not the watcher's command cleanup.
    proc.until [ -s "$TEST_DIR/g.status" ] || fail "no status"
    kill "$_caller"; wait "$_caller" 2>/dev/null
    wait "$_sv" 2>/dev/null; _rc=$?
    assert_eq 5 "$_rc" "the watcher answered for the caller"
}

test_status_2_and_no_exec_for_bad_arguments() {
    ext.proc.supervise; _a=$?
    ext.proc.supervise p; _b=$?
    ext.proc.supervise p 1; _c=$?
    ext.proc.supervise p x cat; _d=$?
    assert_eq 2222 "$_a$_b$_c$_d"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.proc.supervise p x cat'
}
