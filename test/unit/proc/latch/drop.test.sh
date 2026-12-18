# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.latch

test_it_closes_the_descriptor_and_keeps_the_fifo() {
    proc.latch.hold "$TEST_DIR/l" fd
    proc.latch.drop "$fd"; _rc=$?
    assert_eq 0 "$_rc"
    # the io.fd.open way: `true`, not `:` (a redirection that fails on a special builtin ends dash and ksh93), as a simple
    # command (one in a { } group ends them too; ksh93 says 0 for a ( ) subshell whose redirection failed), with 2>/dev/null
    # first so that it already applies when the copy fails
    if true 2>/dev/null <&"$fd"; then fail "descriptor $fd is still open"; fi
    [ -p "$TEST_DIR/l" ] || fail "the FIFO was removed"
}

test_with_path_it_removes_the_fifo() {
    proc.latch.hold "$TEST_DIR/l" fd
    proc.latch.drop "$fd" "$TEST_DIR/l"
    [ ! -e "$TEST_DIR/l" ] || fail "the FIFO is still there"
}

test_status_2_for_bad_arguments() {
    proc.latch.drop; _a=$?
    proc.latch.drop x; _b=$?
    proc.latch.drop 3 p extra; _c=$?
    assert_eq 222 "$_a$_b$_c"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    proc.latch.hold "$TEST_DIR/l" fd
    proc.latch.drop "$fd"
    # the portable io.fd.open (dash, bash 3.2) looks for a free descriptor first
    case $TEST_SHELL in
        dash|bash3) assert_perf 2500 200 'proc.latch.hold "$TEST_DIR/l" fd; proc.latch.drop "$fd"' ;;
        *) assert_perf 500 200 'proc.latch.hold "$TEST_DIR/l" fd; proc.latch.drop "$fd"' ;;
    esac
}
