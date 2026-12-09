# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.latch
# import: proc.start
# import: proc.wait

test_a_release_from_another_process() {
    proc.latch.hold "$TEST_DIR/l" fd
    proc.start h proc.latch.release "$TEST_DIR/l"
    proc.latch.wait "$fd"; _rc=$?
    proc.wait "$h" st
    proc.latch.drop "$fd" "$TEST_DIR/l"
    assert_eq 00 "$_rc$st"
}

test_each_release_is_kept_apart() {
    proc.latch.hold "$TEST_DIR/l" fd
    proc.latch.release "$TEST_DIR/l"
    proc.latch.release "$TEST_DIR/l"
    proc.latch.release "$TEST_DIR/l"
    proc.latch.wait "$fd"; _a=$?
    proc.latch.wait "$fd"; _b=$?
    proc.latch.wait "$fd"; _c=$?
    proc.latch.drop "$fd" "$TEST_DIR/l"
    assert_eq 000 "$_a$_b$_c"
}

test_status_1_when_nobody_holds_it() {
    proc.latch.release "$TEST_DIR/none"; _a=$?
    : >"$TEST_DIR/file"
    proc.latch.release "$TEST_DIR/file"; _b=$?
    assert_eq 11 "$_a$_b"
    [ ! -e "$TEST_DIR/none" ] || fail "a file was made"
}

test_status_1_after_a_drop_that_removed_the_fifo() {
    proc.latch.hold "$TEST_DIR/l" fd
    proc.latch.drop "$fd" "$TEST_DIR/l"
    proc.latch.release "$TEST_DIR/l"; assert_eq 1 $?
}

test_status_2_for_bad_arguments() {
    proc.latch.release; _a=$?
    proc.latch.release ''; _b=$?
    proc.latch.release a b; _c=$?
    assert_eq 222 "$_a$_b$_c"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    proc.latch.hold "$TEST_DIR/l" fd
    # no process: one open, one byte (the releases pile up in the FIFO, a few kilobytes at most)
    assert_perf 500 200 'proc.latch.release "$TEST_DIR/l"'
    proc.latch.drop "$fd" "$TEST_DIR/l"
}
