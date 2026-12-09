# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.start
# import: proc.wait
# import: proc.alive
# import: proc.until
# import: proc.latch
# import: ext.proc.comm
# import: ext.proc.state
. "$TEST_ROOT/test/unit/proc/_helpers.sh"

test_running_then_not() {
    proc.start h sleep 30
    t_track "$h"
    proc.alive "$h"; _a=$?
    kill "$h"; proc.wait "$h" _st
    proc.alive "$h"; _b=$?
    assert_eq 01 "$_a$_b"
}

test_a_zombie_is_not_alive_though_kill_0_finds_it() {
    _zombie_hold
    kill -0 "$_zombie" 2>/dev/null; _k=$?
    proc.alive "$_zombie"; _rc=$?
    _zombie_end
    assert_eq 0 "$_k"
    assert_eq 1 "$_rc"
}

test_a_process_that_was_never_there() {
    proc.alive 99999999; assert_eq 1 $?
}

test_status_2_for_bad_arguments() {
    proc.alive; _a=$?
    proc.alive x; _b=$?
    proc.alive 0; _c=$?
    proc.alive 1 2; _d=$?
    assert_eq 2222 "$_a$_b$_c$_d"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    proc.start h sleep 30
    t_track "$h"
    # kill -0, then the state: no process where /proc can be read, one ps elsewhere
    assert_perf 25000 30 'proc.alive "$h"'
    kill "$h"; proc.wait "$h" _st
}
