# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.sem
# import: proc.latch
# import: proc.gone
# import: ext.proc.watchdog
# import: is.digit
# import: proc.until
. "$TEST_ROOT/test/unit/proc/_helpers.sh"

_sem_run_file_exists() { [ -f "$1" ]; }

test_it_gives_cmds_status_and_the_token_back() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    _f() { printf '%s\n' "$1" >"$TEST_DIR/out"; return 3; }
    proc.sem.run "$TEST_DIR/s" _f hello; _rc=$?
    _tokens "$TEST_DIR/s" "$fd"
    _recs=$(ls "$TEST_DIR/s.holders")
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 3 "$_rc"; assert_eq 1 "$_n"; assert_eq '' "$_recs"
    assert_eq hello "$(cat "$TEST_DIR/out")"
}

test_a_public_dotted_name_and_an_external_command() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    proc.sem.run "$TEST_DIR/s" is.digit 12; _a=$?
    proc.sem.run "$TEST_DIR/s" sh -c 'exit 4'; _b=$?
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 04 "$_a$_b"
}

test_cmd_reads_this_shells_stdin() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    printf 'line\n' >"$TEST_DIR/in"
    proc.sem.run "$TEST_DIR/s" sh -c 'IFS= read -r x; printf "%s\n" "got $x"' <"$TEST_DIR/in" >"$TEST_DIR/out"
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 'got line' "$(cat "$TEST_DIR/out")"
}

# Two runs on a mutex: A holds it and waits on a gate; B says it is about to take the mutex, then the gate opens.  B's
# CMD can only start after A's has ended.  (Were the mutex broken, B could start first; the test cannot fail when it works.)
test_a_mutex_runs_one_cmd_at_a_time() {
    proc.sem.new "$TEST_DIR/m" 1 fd
    proc.latch.hold "$TEST_DIR/gate" _gate
    _ready_hold
    ( proc.sem.run "$TEST_DIR/m" sh -c 'echo "in A" >>"$1"; read -r _ <"$2"; echo "out A" >>"$1"' \
        x "$TEST_DIR/log" "$TEST_DIR/gate" ) &
    _a=$!
    t_track "$_a"
    proc.until -t 10 _sem_run_file_exists "$TEST_DIR/log" || fail 'A did not acquire the mutex within 10 seconds'
    ( proc.latch.release "$TEST_DIR/ready"; proc.sem.run "$TEST_DIR/m" sh -c 'echo "in B" >>"$1"; echo "out B" >>"$1"' \
        x "$TEST_DIR/log" ) &
    _b=$!
    t_track "$_b"
    _ready_wait
    proc.latch.release "$TEST_DIR/gate"
    wait "$_a"; wait "$_b"
    proc.sem.drop "$fd" "$TEST_DIR/m"
    proc.latch.drop "$_gate"
    assert_eq 'in A
out A
in B
out B' "$(cat "$TEST_DIR/log")"
}

# The shell running proc.sem.run is KILLed while CMD holds the token: CMD keeps it while it runs, and once it has ended the
# next wait gives it back.  CMD writes its id, then waits on a gate; the record's appearing and CMD's end are not events this
# shell can wait for (polled); the last wait is bounded by a watchdog, so a token never given back shows as status 137.
test_a_token_survives_its_runner_and_comes_back_after_cmd() {
    proc.sem.new "$TEST_DIR/m" 1 fd
    proc.latch.hold "$TEST_DIR/id" _id
    proc.latch.hold "$TEST_DIR/gate" _gate
    ( proc.sem.run "$TEST_DIR/m" sh -c 'printf "%s\n" "$$" 1<>"$1"; read -r _ <"$2"' x "$TEST_DIR/id" "$TEST_DIR/gate" ) &
    _r=$!
    t_track "$_r"
    IFS= read -r _cmd <&"$_id"
    t_track "$_cmd"
    proc.until [ -f "$TEST_DIR/m.holders/$_cmd.1" ] || fail "no record for $_cmd"
    kill -KILL "$_r"; wait "$_r" 2>/dev/null
    proc.latch.release "$TEST_DIR/gate"
    proc.gone "$_cmd" 10 || fail "CMD did not end"
    ( proc.sem.wait "$TEST_DIR/m" ) &
    _w=$!
    t_track "$_w"
    ( ext.proc.watchdog -s KILL 10 "$TEST_DIR/flag" "$_w" ) >/dev/null 2>&1 &
    _wd=$!
    t_track "$_wd"
    wait "$_w"; _rc=$?
    kill -KILL "$_wd" 2>/dev/null; wait "$_wd" 2>/dev/null
    [ ! -f "$TEST_DIR/flag.sleep" ] || kill "$(cat "$TEST_DIR/flag.sleep")" 2>/dev/null
    proc.sem.drop "$fd" "$TEST_DIR/m"
    proc.latch.drop "$_id"; proc.latch.drop "$_gate"
    assert_eq 0 "$_rc"
}

test_status_2_when_cmd_was_not_run() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    proc.sem.run; _a=$?
    proc.sem.run "$TEST_DIR/s"; _b=$?
    proc.sem.run '' true; _c=$?
    proc.sem.run "$TEST_DIR/s" no_such_command_shlibs_xyz; _d=$?
    proc.sem.run "$TEST_DIR/none" true; _e=$?
    _tokens "$TEST_DIR/s" "$fd"
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 22222 "$_a$_b$_c$_d$_e"
    assert_eq 1 "$_n"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    # the wait, a fork for true, the record, the wait for it, the post (one rm for the record)
    assert_perf 30000 20 'proc.sem.run "$TEST_DIR/s" true'
    proc.sem.drop "$fd" "$TEST_DIR/s"
}
