# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.sem
# import: io.fd.open

test_it_closes_the_descriptor() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    proc.sem.drop "$fd"; _rc=$?
    assert_eq 0 "$_rc"
    # the io.fd.open way: a simple command with `true` (see proc.latch.drop's test)
    if true 2>/dev/null <&"$fd"; then fail "descriptor $fd is still open"; fi
    [ -p "$TEST_DIR/s" ] || fail "the FIFO was removed"
    ext.fs.remove -r "$TEST_DIR/s" "$TEST_DIR/s.holders"
}

test_with_path_it_removes_the_fifo_and_the_records() {
    proc.sem.new "$TEST_DIR/s" 1 fd
    proc.sem.wait "$TEST_DIR/s" "$$"
    proc.sem.drop "$fd" "$TEST_DIR/s"
    [ ! -e "$TEST_DIR/s" ] || fail "the FIFO is still there"
    [ ! -e "$TEST_DIR/s.holders" ] || fail "the records are still there"
    proc.sem.wait "$TEST_DIR/s"; assert_eq 1 $?
}

test_status_2_for_bad_arguments() {
    proc.sem.drop; _a=$?
    proc.sem.drop x; _b=$?
    proc.sem.drop 3 p extra; _c=$?
    assert_eq 222 "$_a$_b$_c"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    : >"$TEST_DIR/f"
    # the close only (with an open to have something to close: dash's descriptors stop at 9, so no fixed number)
    case $TEST_SHELL in
        dash|bash3) assert_perf 2500 200 'io.fd.open fd r "$TEST_DIR/f"; proc.sem.drop "$fd"' ;;
        *) assert_perf 500 200 'io.fd.open fd r "$TEST_DIR/f"; proc.sem.drop "$fd"' ;;
    esac
}
