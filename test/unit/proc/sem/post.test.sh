# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.sem
. "$TEST_ROOT/test/unit/proc/_helpers.sh"

test_it_gives_one_token_back() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    proc.sem.wait "$TEST_DIR/s"
    proc.sem.post "$TEST_DIR/s"; _rc=$?
    _tokens "$TEST_DIR/s" "$fd"
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 0 "$_rc"; assert_eq 1 "$_n"
}

test_with_pid_it_removes_the_record_first() {
    proc.sem.new "$TEST_DIR/s" 2 fd
    proc.sem.wait "$TEST_DIR/s" "$$"
    proc.sem.wait "$TEST_DIR/s" "$$"
    proc.sem.post "$TEST_DIR/s" "$$"
    [ -f "$TEST_DIR/s.holders/$$.1" ] || fail "the first record went"
    [ ! -e "$TEST_DIR/s.holders/$$.2" ] || fail "the second record is still there"
    proc.sem.post "$TEST_DIR/s" "$$"
    [ ! -e "$TEST_DIR/s.holders/$$.1" ] || fail "the first record is still there"
    _tokens "$TEST_DIR/s" "$fd"
    proc.sem.drop "$fd" "$TEST_DIR/s"
    assert_eq 2 "$_n"
}

test_status_1_when_it_is_not_a_semaphore() {
    proc.sem.post "$TEST_DIR/none"; _a=$?
    : >"$TEST_DIR/file"
    proc.sem.post "$TEST_DIR/file"; _b=$?
    assert_eq 11 "$_a$_b"
    [ ! -e "$TEST_DIR/none" ] || fail "a file was made"
}

test_status_2_for_bad_arguments() {
    proc.sem.post; _a=$?
    proc.sem.post ''; _b=$?
    proc.sem.post "$TEST_DIR/s" x; _c=$?
    proc.sem.post "$TEST_DIR/s" 1 2; _d=$?
    assert_eq 2222 "$_a$_b$_c$_d"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    # no process: the token, then an empty holders directory (the tokens pile up: a few hundred bytes)
    assert_perf 1000 100 'proc.sem.post "$TEST_DIR/s"'
    proc.sem.drop "$fd" "$TEST_DIR/s"
}
