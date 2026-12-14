# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.start
# import: proc.wait
# import: proc.stop
# import: proc.alive
# import: proc.gone
# import: proc.latch
# import: fs.file.tmpdir
. "$TEST_ROOT/test/unit/proc/_helpers.sh"

# A child that traps TERM ends in its own way: its trap writes a file.  It says it is ready (trap set, its sleep started)
# on a latch, so the TERM cannot come before the trap.
test_a_process_that_traps_term_ends_by_its_trap() {
    _ready_hold
    proc.start h sh -c 'trap "kill \$s 2>/dev/null; : >\"\$2\"; exit 0" TERM; sleep 30 & s=$!; printf "\n" 1<>"$1"; wait "$s"' \
        x "$TEST_DIR/ready" "$TEST_DIR/term"
    t_track "$h"
    _ready_wait
    proc.stop -k 30 "$h"; _rc=$?
    assert_eq 0 "$_rc"
    [ -e "$TEST_DIR/term" ] || fail "its TERM trap did not run"
    proc.alive "$h" && fail "still running"
    return 0
}

# One that ignores TERM is KILLed when the grace is over.
test_a_process_that_ignores_term_is_killed_after_the_grace() {
    _ready_hold
    proc.start h sh -c 'trap "" TERM; printf "\n" 1<>"$1"; exec sleep 30' x "$TEST_DIR/ready"
    t_track "$h"
    _ready_wait
    proc.stop -k 0.2 "$h"; _rc=$?
    assert_eq 0 "$_rc"
    proc.alive "$h" && fail "still running"
    return 0
}

# _tree: a sh started with proc.start (h) with a sleep of its own (_g), whose id it writes to a latch FIFO this shell
# holds, so both exist when the read returns.
_tree() {
    proc.latch.hold "$TEST_DIR/id" _id
    proc.start h sh -c 'sleep 30 & printf "%s\n" "$!" >"$1"; wait' x "$TEST_DIR/id"
    t_track "$h"
    IFS= read -r _g <&"$_id"
    t_track "$_g"
    proc.latch.drop "$_id"
}

test_t_stops_the_whole_tree() {
    _tree
    proc.stop -t "$h"; _rc=$?
    assert_eq 0 "$_rc"
    proc.gone "$_g" || fail "the grandchild $_g is still running"
}

test_without_t_a_grandchild_is_left_running() {
    _tree
    proc.stop "$h"
    proc.alive "$_g"; _rc=$?
    kill "$_g" 2>/dev/null
    assert_eq 0 "$_rc"
}

# A process this shell did not start cannot be waited for: it is polled until it has gone.
test_a_process_that_is_not_this_shells_child() {
    ( proc.start h sleep 30 >/dev/null; printf '%s\n' "$h" >"$TEST_DIR/handle" ) &
    _maker=$!
    t_track "$_maker"
    proc.until [ -s "$TEST_DIR/handle" ] || fail "no process handle"
    IFS= read -r h <"$TEST_DIR/handle"
    wait "$_maker" 2>/dev/null
    t_track "$h"
    proc.stop "$h"; _rc=$?
    assert_eq 0 "$_rc"
    proc.gone "$h" || fail "still running"
}

test_several_at_once_and_one_already_gone() {
    proc.start a sleep 30
    proc.start b sleep 30
    proc.start c true
    t_track "$a" "$b"
    proc.wait "$c" _st
    proc.stop "$a" "$b" "$c"; _rc=$?
    assert_eq 0 "$_rc"
    proc.alive "$a" || proc.alive "$b" && fail "still running"
    return 0
}

test_no_watchdog_file_is_left() {
    proc.start h sleep 30
    t_track "$h"
    proc.stop "$h"
    fs.file.tmpdir shlibs-proc _d
    _left=$(ls "$_d")
    assert_eq '' "$_left"
}

test_status_2_and_nothing_sent_for_bad_arguments() {
    proc.start h sleep 30
    t_track "$h"
    proc.stop; _a=$?
    proc.stop -x "$h"; _b=$?
    proc.stop -k; _c=$?
    proc.stop -k abc "$h"; _d=$?
    proc.stop 0; _e=$?
    proc.stop "$h" abc; _f=$?
    proc.stop -t; _g=$?
    proc.alive "$h"; _alive=$?
    kill "$h"; proc.wait "$h" _st
    assert_eq 2222222 "$_a$_b$_c$_d$_e$_f$_g"
    assert_eq 0 "$_alive"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # a start, then the stop: TERM, the watchdog (a sh, its sleep's sh), the wait, the watchdog's end, one rm
    assert_perf 60000 10 'proc.start h sleep 30; proc.stop "$h"'
}
