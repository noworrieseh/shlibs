# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.latch
# import: proc.start
# import: proc.wait
# import: ext.proc.watchdog
. "$TEST_ROOT/test/unit/proc/_helpers.sh"

test_a_release_before_the_wait_returns_at_once() {
    proc.latch.hold "$TEST_DIR/l" fd
    proc.latch.release "$TEST_DIR/l"
    proc.latch.wait "$fd"; _rc=$?
    proc.latch.drop "$fd" "$TEST_DIR/l"
    assert_eq 0 "$_rc"
}

# The waiter is a background subshell that traps TERM; a TERM ends it whether it comes before or during the wait (see
# _term_ends in _helpers.sh for the instant dash and bash 3.2 miss).  It says it is ready (trap set) on a second latch.
test_a_trapped_term_ends_a_waiter() {
    proc.latch.hold "$TEST_DIR/l" fd
    proc.latch.hold "$TEST_DIR/ready" _ready
    ( trap 'exit 5' TERM; proc.latch.release "$TEST_DIR/ready"; proc.latch.wait "$fd"; exit 9 ) &
    _w=$!
    t_track "$_w"
    proc.latch.wait "$_ready"
    _term_ends "$_w"
    proc.latch.drop "$fd" "$TEST_DIR/l"
    proc.latch.drop "$_ready" "$TEST_DIR/ready"
    assert_eq 5 "$_rc"
}

test_status_2_for_bad_arguments() {
    proc.latch.wait; _a=$?
    proc.latch.wait x; _b=$?
    proc.latch.wait 3 4; _c=$?
    assert_eq 222 "$_a$_b$_c"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    proc.latch.hold "$TEST_DIR/l" fd
    # one release and the wait that takes it: no process
    assert_perf 500 200 'proc.latch.release "$TEST_DIR/l"; proc.latch.wait "$fd"'
    proc.latch.drop "$fd" "$TEST_DIR/l"
}
