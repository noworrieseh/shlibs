# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.sem
. "$TEST_ROOT/test/unit/proc/_helpers.sh"

test_the_tokens_of_holders_that_ended_come_back() {
    proc.sem.new "$TEST_DIR/s" 2 fd
    _dead_pid; _d1=$_dead
    _dead_pid; _d2=$_dead
    proc.sem.wait "$TEST_DIR/s" "$_d1"
    proc.sem.wait "$TEST_DIR/s" "$_d2"
    proc.sem.reclaim "$TEST_DIR/s"; _rc=$?
    _tokens "$TEST_DIR/s" "$fd"
    _recs=$(ls "$TEST_DIR/s.holders")
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 0 "$_rc"; assert_eq 2 "$_n"; assert_eq '' "$_recs"
}

test_a_running_holder_keeps_its_token() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    proc.sem.wait "$TEST_DIR/s" "$$"
    proc.sem.reclaim "$TEST_DIR/s"
    _tokens "$TEST_DIR/s" "$fd"
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 0 "$_n"
}

# Reclaims at once in several processes give each token back once (a record is claimed by renaming it first).  Each runs in
# a ( ) subshell: bash 3.2 execs a `command X` inside a function run with & itself, ending the job with it (lib/proc/DESIGN.md).
test_reclaims_at_once_give_a_token_back_once() {
    proc.sem.new "$TEST_DIR/s" 3 fd
    _dead_pid; _d1=$_dead
    _dead_pid; _d2=$_dead
    _dead_pid; _d3=$_dead
    proc.sem.wait "$TEST_DIR/s" "$_d1"
    proc.sem.wait "$TEST_DIR/s" "$_d2"
    proc.sem.wait "$TEST_DIR/s" "$_d3"
    ( proc.sem.reclaim "$TEST_DIR/s" ) & _a=$!
    ( proc.sem.reclaim "$TEST_DIR/s" ) & _b=$!
    ( proc.sem.reclaim "$TEST_DIR/s" ) & _c=$!
    ( proc.sem.reclaim "$TEST_DIR/s" ) & _e=$!
    wait "$_a"; wait "$_b"; wait "$_c"; wait "$_e"
    _tokens "$TEST_DIR/s" "$fd"
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 3 "$_n"
}

test_status_1_when_it_is_not_a_semaphore_and_2_for_bad_arguments() {
    proc.sem.reclaim "$TEST_DIR/none"; _a=$?
    proc.sem.reclaim; _b=$?
    proc.sem.reclaim ''; _c=$?
    proc.sem.reclaim a b; _d=$?
    assert_eq 1222 "$_a$_b$_c$_d"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    proc.sem.wait "$TEST_DIR/s" "$$"
    # one record, of a running holder: kill -0 finds it, no process (about 0.1 ms; ksh93 1.2 ms)
    case $TEST_SHELL in
        ksh) assert_perf 5000 100 'proc.sem.reclaim "$TEST_DIR/s"' ;;
        *) assert_perf 500 100 'proc.sem.reclaim "$TEST_DIR/s"' ;;
    esac
    proc.sem.drop "$fd" "$TEST_DIR/s"
}
