# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.start
# import: proc.wait
# import: proc.gone
# import: proc.latch
# import: ext.proc.comm
# import: ext.proc.state
. "$TEST_ROOT/test/unit/proc/_helpers.sh"

test_a_process_that_has_ended() {
    proc.start h true
    proc.wait "$h" _st
    proc.gone "$h"; assert_eq 0 $?
}

test_a_running_process_without_seconds_is_status_1_at_once() {
    proc.start h sleep 30
    t_track "$h"
    proc.gone "$h"; _rc=$?
    kill "$h"; proc.wait "$h" _st
    assert_eq 1 "$_rc"
}

test_a_running_process_is_status_1_after_seconds() {
    proc.start h sleep 30
    t_track "$h"
    proc.gone "$h" 0.2; _rc=$?
    kill "$h"; proc.wait "$h" _st
    assert_eq 1 "$_rc"
}

# A grandchild (not this shell's to wait for) that ends while proc.gone polls.  Its parent writes its id to a latch FIFO
# this shell holds, so it exists when the read returns; this shell ends it.
test_a_process_that_is_not_a_child_is_seen_to_end() {
    proc.latch.hold "$TEST_DIR/id" _id
    proc.start h sh -c 'sleep 30 & printf "%s\n" "$!" >"$1"; wait' x "$TEST_DIR/id"
    t_track "$h"
    IFS= read -r _g <&"$_id"
    t_track "$_g"
    proc.gone "$_g"; _a=$?
    kill "$_g"
    proc.gone "$_g" 10; _b=$?
    proc.wait "$h" _st
    proc.latch.drop "$_id"
    assert_eq 10 "$_a$_b"
}

test_a_zombie_has_ended() {
    _zombie_hold
    proc.gone "$_zombie"; _rc=$?
    _zombie_end
    assert_eq 0 "$_rc"
}

test_status_2_for_bad_arguments() {
    proc.gone; _a=$?
    proc.gone x; _b=$?
    proc.gone 0; _c=$?
    proc.gone 1 x; _d=$?
    proc.gone 1 2 3; _e=$?
    assert_eq 22222 "$_a$_b$_c$_d$_e"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # one state check: no process where /proc can be read, one ps elsewhere
    assert_perf 25000 30 'proc.gone 99999999'
}
