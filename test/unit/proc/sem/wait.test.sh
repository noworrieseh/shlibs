# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.sem
# import: proc.latch
# import: ext.proc.watchdog
. "$TEST_ROOT/test/unit/proc/_helpers.sh"

test_it_takes_one_token() {
    proc.sem.new "$TEST_DIR/s" 2 fd
    proc.sem.wait "$TEST_DIR/s"; _rc=$?
    _tokens "$TEST_DIR/s" "$fd"
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 0 "$_rc"; assert_eq 1 "$_n"
}

test_with_pid_it_records_the_holder() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    proc.sem.wait "$TEST_DIR/s" "$$"
    [ -f "$TEST_DIR/s.holders/$$.1" ] || fail "no record"
    proc.sem.drop "$fd" "$TEST_DIR/s"
}

# A recorded holder that has ended without posting: the next wait gives its token back first, and takes it.
test_the_token_of_a_holder_that_ended_is_given_back() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    _dead_pid
    proc.sem.wait "$TEST_DIR/s" "$_dead"
    _tokens "$TEST_DIR/s" "$fd"; _before=$_n
    proc.sem.wait "$TEST_DIR/s"; _rc=$?
    [ ! -e "$TEST_DIR/s.holders/$_dead.1" ] || fail "the record is still there"
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 0 "$_before"; assert_eq 0 "$_rc"
}

test_the_token_of_a_running_holder_is_kept() {
    proc.sem.new "$TEST_DIR/s" 2 fd
    proc.sem.wait "$TEST_DIR/s" "$$"
    proc.sem.wait "$TEST_DIR/s"
    _tokens "$TEST_DIR/s" "$fd"
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 0 "$_n"
}

# A waiter with no token to take blocks; a trapped TERM ends it (_term_ends, in
# _helpers.sh: a second TERM for the instant dash and bash 3.2 miss, and a KILL, 137, instead of a hung run).  It says it
# is ready (trap set) on a latch.
test_a_trapped_term_ends_a_waiter() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    proc.sem.wait "$TEST_DIR/s"
    _ready_hold
    ( trap 'exit 5' TERM; proc.latch.release "$TEST_DIR/ready"; proc.sem.wait "$TEST_DIR/s"; exit 9 ) &
    _w=$!
    t_track "$_w"
    _ready_wait
    _term_ends "$_w"
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 5 "$_rc"
}

test_status_1_when_it_is_not_a_semaphore() {
    proc.sem.wait "$TEST_DIR/none"; assert_eq 1 $?
}

test_status_2_for_bad_arguments() {
    proc.sem.wait; _a=$?
    proc.sem.wait ''; _b=$?
    proc.sem.wait "$TEST_DIR/s" x; _c=$?
    proc.sem.wait "$TEST_DIR/s" 1 2; _d=$?
    assert_eq 2222 "$_a$_b$_c$_d"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    # no process: the open, an empty holders directory, the read, the close (and the post that gives the token back); dash's
    # io.fd.open looks for a free descriptor first (3.3 ms measured), bash 3.2's portable one too (0.55 ms)
    case $TEST_SHELL in
        dash) assert_perf 15000 100 'proc.sem.wait "$TEST_DIR/s"; proc.sem.post "$TEST_DIR/s"' ;;
        bash3) assert_perf 2500 100 'proc.sem.wait "$TEST_DIR/s"; proc.sem.post "$TEST_DIR/s"' ;;
        *) assert_perf 2500 100 'proc.sem.wait "$TEST_DIR/s"; proc.sem.post "$TEST_DIR/s"' ;;
    esac
    proc.sem.drop "$fd" "$TEST_DIR/s"
}
