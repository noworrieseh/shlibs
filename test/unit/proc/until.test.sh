# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.until
# import: proc.latch
# import: proc.wait
# import: str.isdigit

test_a_condition_that_is_true_returns_at_once() {
    proc.until -t 0 true; assert_eq 0 $?
    proc.until [ -d "$TEST_DIR" ]; assert_eq 0 $? "[ with its arguments"
}

# A file another process writes: the writer is let go just before the wait, so the wait sees it either at once or a
# check later.  Either way the status is 0.
test_a_condition_that_comes_true_is_seen() {
    proc.latch.hold "$TEST_DIR/go" _go
    ( proc.latch.wait "$_go"; : >"$TEST_DIR/f" ) &
    _w=$!
    proc.latch.release "$TEST_DIR/go"
    proc.until -t 10 [ -f "$TEST_DIR/f" ]; assert_eq 0 $?
    proc.wait "$_w"; proc.latch.drop "$_go" "$TEST_DIR/go"
}

test_status_1_when_the_time_runs_out() {
    proc.until -t 0 false; assert_eq 1 $? "-t 0: one try"
    proc.until -t 0.1 false; assert_eq 1 $? "a tenth of a second"
    _two() { return 2; }
    proc.until -t 0.05 _two; assert_eq 1 $? "any status but 0 is not yet"
}

test_cmd_runs_in_this_shell_with_its_arguments() {
    _n=0
    _count() { _n=$((_n + 1)); [ "$_n" -ge "$1" ]; }
    proc.until -t 5 _count 3; assert_eq 0 $?
    assert_eq 3 "$_n" "three checks, counted in this shell"
}

test_a_public_dotted_name_is_called_as_its_function() {
    proc.until -t 0 str.isdigit 12; assert_eq 0 $?
    proc.until -t 0 str.isdigit x; assert_eq 1 $?
}

test_status_2_for_bad_arguments() {
    proc.until; _a=$?
    proc.until -t; _b=$?
    proc.until -t x true; _c=$?
    proc.until -t 1; _d=$?
    proc.until no_such_command_shlibs_xyz; _e=$?
    assert_eq 22222 "$_a$_b$_c$_d$_e"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # true at once: no sleep, the command lookup and one call
    assert_perf 300 200 'proc.until true'
}
