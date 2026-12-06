# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.proc.supervise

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

test_the_commands_exit_status_is_recorded() {
    mkfifo "$TEST_DIR/q.in" "$TEST_DIR/q.out"
    ( ext.proc.supervise "$TEST_DIR/q" "$$" sh -c 'exit 3' ) </dev/null >/dev/null 2>&1 &
    _sv=$!
    t_track "$_sv"
    # the supervisor opens the fifos for the command before it runs: meet it on both ends
    exec 8>"$TEST_DIR/q.in"
    exec 9<"$TEST_DIR/q.out"
    exec 8>&-
    exec 9<&-
    wait "$_sv" 2>/dev/null; _rc=$?
    assert_eq 3 "$_rc"
    IFS= read -r _st < "$TEST_DIR/q.status"
    assert_eq 3 "$_st"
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
