# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.latch

test_it_makes_the_fifo_and_holds_it() {
    proc.latch.hold "$TEST_DIR/l" fd; _rc=$?
    assert_eq 0 "$_rc"
    [ -p "$TEST_DIR/l" ] || fail "no FIFO"
    case $fd in ''|*[!0123456789]*) fail "fd: $fd" ;; esac
    proc.latch.drop "$fd" "$TEST_DIR/l"
}

test_a_fifo_that_is_there_is_held_again() {
    proc.latch.hold "$TEST_DIR/l" a
    proc.latch.drop "$a"
    proc.latch.hold "$TEST_DIR/l" b; _rc=$?
    proc.latch.release "$TEST_DIR/l"
    proc.latch.wait "$b"; _w=$?
    proc.latch.drop "$b" "$TEST_DIR/l"
    assert_eq 00 "$_rc$_w"
}

test_a_release_after_the_hold_is_kept_until_the_wait() {
    proc.latch.hold "$TEST_DIR/l" fd
    proc.latch.release "$TEST_DIR/l"
    proc.latch.wait "$fd"; _rc=$?
    proc.latch.drop "$fd" "$TEST_DIR/l"
    assert_eq 0 "$_rc"
}

test_status_1_when_the_fifo_cannot_be_made() {
    proc.latch.hold "$TEST_DIR/no/such/dir/l" fd; assert_eq 1 $?
}

test_status_2_for_bad_arguments() {
    : >"$TEST_DIR/file"
    proc.latch.hold; _a=$?
    proc.latch.hold "$TEST_DIR/l"; _b=$?
    proc.latch.hold '' fd; _c=$?
    proc.latch.hold "$TEST_DIR/l" 1bad; _d=$?
    proc.latch.hold "$TEST_DIR/file" fd; _e=$?
    proc.latch.hold "$TEST_DIR" fd; _f=$?
    assert_eq 222222 "$_a$_b$_c$_d$_e$_f"
    [ ! -e "$TEST_DIR/l" ] || fail "a FIFO was made for a bad call"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    proc.latch.hold "$TEST_DIR/l" fd
    proc.latch.drop "$fd"
    # the FIFO is there: no process, one open (and the close); the portable io.fd.open (dash, bash 3.2) looks for a free descriptor first
    case $TEST_SHELL in
        dash|bash3) assert_perf 2500 200 'proc.latch.hold "$TEST_DIR/l" fd; proc.latch.drop "$fd"' ;;
        *) assert_perf 500 200 'proc.latch.hold "$TEST_DIR/l" fd; proc.latch.drop "$fd"' ;;
    esac
}
