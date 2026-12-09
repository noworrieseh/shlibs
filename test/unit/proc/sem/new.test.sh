# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.sem
# import: proc.latch
. "$TEST_ROOT/test/unit/proc/_helpers.sh"

test_n_tokens_and_no_more() {
    proc.sem.new "$TEST_DIR/s" 3 fd; _rc=$?
    assert_eq 0 "$_rc"
    [ -p "$TEST_DIR/s" ] || fail "no FIFO"
    [ -d "$TEST_DIR/s.holders" ] || fail "no holders directory"
    _tokens "$TEST_DIR/s" "$fd"
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 3 "$_n"
}

test_a_mutex_is_a_semaphore_of_one() {
    proc.sem.new "$TEST_DIR/m" 1 fd
    proc.sem.wait "$TEST_DIR/m"; _a=$?
    _tokens "$TEST_DIR/m" "$fd"
    proc.sem.drop "$fd" "$TEST_DIR/m"
    assert_eq 0 "$_a"; assert_eq 0 "$_n"
}

test_status_1_when_it_is_there_already() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    proc.sem.new "$TEST_DIR/s" 1 fd2; _rc=$?
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 1 "$_rc"
}

test_status_2_for_bad_arguments() {
    proc.sem.new; _a=$?
    proc.sem.new "$TEST_DIR/s" 0 fd; _b=$?
    proc.sem.new "$TEST_DIR/s" 513 fd; _c=$?
    proc.sem.new "$TEST_DIR/s" x fd; _d=$?
    proc.sem.new "$TEST_DIR/s" 1 1bad; _e=$?
    proc.sem.new '' 1 fd; _f=$?
    proc.sem.new "$TEST_DIR/s" 01 fd; _g=$?
    assert_eq 2222222 "$_a$_b$_c$_d$_e$_f$_g"
    [ ! -e "$TEST_DIR/s" ] || fail "made for a bad call"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # mkfifo and mkdir (two processes), the open, the tokens; drop removes both (one rm)
    assert_perf 30000 10 'proc.sem.new "$TEST_DIR/p" 4 fd; proc.sem.drop "$fd" "$TEST_DIR/p"'
}
