# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.sequence
. "$TEST_ROOT/test/unit/data/sequence/_helpers.sh"

test_gives_the_numbers_in_order() {
    data.sequence.new S 1 10 3
    data.sequence.iter S CUR
    out=
    while data.sequence.next CUR n; do out="$out$n "; done
    assert_eq '1 4 7 10 ' "$out"
}

test_counts_down() {
    data.sequence.new S 10 1 -3
    data.sequence.iter S CUR
    out=
    while data.sequence.next CUR n; do out="$out$n "; done
    assert_eq '10 7 4 1 ' "$out"
}

test_negative_numbers() {
    data.sequence.new S -4 2 3
    walk S
    assert_eq '-4 -1 2 ' "$W"
    data.sequence.new S -1 -7 -3
    walk S
    assert_eq '-1 -4 -7 ' "$W"
}

test_status_while_walking() {
    data.sequence.new S 5 5
    data.sequence.iter S CUR
    assert_rc 0 'data.sequence.next CUR n'
    assert_eq 5 "$n"
    assert_rc 1 'data.sequence.next CUR n'          # run out
    assert_rc 2 'data.sequence.next CUR n'          # the cursor was dropped at the end
}

test_the_end_removes_the_cursor() {
    data.sequence.new S 1 2
    data.sequence.iter S CUR
    while data.sequence.next CUR n; do :; done
    assert_no_vars CUR
}

test_the_variable_is_left_alone_at_the_end() {
    data.sequence.new S 1 1
    data.sequence.iter S CUR
    data.sequence.next CUR n
    n=keep
    data.sequence.next CUR n
    assert_eq keep "$n"
}

test_an_empty_sequence() {
    data.sequence.new S 2 1
    data.sequence.iter S CUR
    n=keep
    assert_rc 1 'data.sequence.next CUR n'
    assert_eq keep "$n"
    assert_no_vars CUR
}

test_a_count_down_of_the_wrong_sign_is_empty() {
    data.sequence.new S 1 5 -1
    data.sequence.iter S CUR
    assert_rc 1 'data.sequence.next CUR n'
    data.sequence.new S 5 1 1
    data.sequence.iter S CUR
    assert_rc 1 'data.sequence.next CUR n'
}

test_a_step_past_the_end_still_gives_the_start() {
    data.sequence.new S 1 3 100
    walk S
    assert_eq '1 ' "$W"
}

# 18 digits: adding the step to the last number cannot overflow a 64-bit word (see data.sequence._int)
test_the_largest_numbers_do_not_overflow() {
    data.sequence.new S 999999999999999998 999999999999999999
    walk S
    assert_eq '999999999999999998 999999999999999999 ' "$W"
    data.sequence.new S 1 999999999999999999 999999999999999999
    walk S
    assert_eq '1 ' "$W" "1 plus the step passes END, and does not wrap"
    data.sequence.new S -1 -999999999999999999 -999999999999999999
    walk S
    assert_eq '-1 ' "$W"
    data.sequence.new S -999999999999999999 999999999999999999 999999999999999999
    walk S
    assert_eq '-999999999999999999 0 999999999999999999 ' "$W"
    data.sequence.new S 999999999999999999 -999999999999999999 -999999999999999999
    walk S
    assert_eq '999999999999999999 0 -999999999999999999 ' "$W"
}

test_loop_runs_in_the_current_shell() {
    data.sequence.new S 1 100
    data.sequence.iter S CUR
    total=0
    while data.sequence.next CUR n; do total=$((total + n)); done
    assert_eq 5050 "$total"
}

test_break_then_iterfree() {
    data.sequence.new S 1 3
    data.sequence.iter S CUR
    while data.sequence.next CUR n; do break; done
    assert_eq 1 "$n"
    data.sequence.iterfree CUR
    assert_no_vars CUR
}

test_the_walk_resumes_after_a_break() {
    data.sequence.new S 1 5
    data.sequence.iter S CUR
    while data.sequence.next CUR n; do [ "$n" -lt 2 ] || break; done
    data.sequence.next CUR n
    assert_eq 3 "$n"
    data.sequence.iterfree CUR
}

test_a_name_that_is_not_a_cursor_is_status_2() {
    data.sequence.next NEVERMADE n; assert_eq 2 $? "never made"
    EMPTY=;        data.sequence.next EMPTY n; assert_eq 2 $? "empty"
    TEXT=hello;    data.sequence.next TEXT n; assert_eq 2 $? "letters"
    SEMI='1;ls 2 1'; data.sequence.next SEMI n; assert_eq 2 $? "a command"
    DOLLAR='$1 2 1'; data.sequence.next DOLLAR n; assert_eq 2 $? "an expansion"
    DOT='1.5 2 1'; data.sequence.next DOT n; assert_eq 2 $? "a point"
    assert_eq "hello" "$TEXT" "the variable is untouched"
}

test_the_cursor_and_the_variable_may_not_share_a_name() {
    data.sequence.new S 1 3
    data.sequence.iter S CUR
    data.sequence.next CUR CUR; assert_eq 2 $?
    data.sequence.next CUR n
    assert_eq 1 "$n" "the cursor is intact: its first number is still to come"
}

test_awkward_numbers_do_not_run_anything() {
    data.sequence.new S 1 2
    data.sequence.iter S CUR
    data.sequence.next CUR 'n;touch pwned'; assert_eq 2 $?
    data.sequence.next 'CUR;touch pwned' n; assert_eq 2 $?
    if [ -e pwned ]; then fail "a name was executed"; fi
}

test_two_cursors_are_independent() {
    data.sequence.new S 1 3
    data.sequence.iter S A
    data.sequence.next A x
    data.sequence.iter S B
    data.sequence.next B y
    data.sequence.next A x2
    assert_eq 1 "$x"; assert_eq 1 "$y"; assert_eq 2 "$x2"
}

test_bad_arguments() {
    data.sequence.new S 1 3
    data.sequence.iter S CUR
    assert_rc 2 'data.sequence.next'
    assert_rc 2 'data.sequence.next CUR'
    assert_rc 2 'data.sequence.next CUR n m'
    assert_rc 2 "data.sequence.next 'bad name' n"
    assert_rc 2 "data.sequence.next CUR 'bad name'"
    assert_rc 2 "data.sequence.next CUR ''"
    data.sequence.next CUR n
    assert_eq 1 "$n" "the failed calls moved nothing"
}

test_leaves_no_variables_behind() {
    data.sequence.new S 1 3
    data.sequence.iter S CUR
    while data.sequence.next CUR n; do :; done
    assert_no_vars __dsn_
}

# ---- performance ------------------------------------------------------------

# one number is a case, a few expansions and two retvars; it costs the same at the first number and the
# billionth: 32 us in dash, 56 to 68 in the others (measured)
test_perf() {
    data.sequence.new P 1 1000000000
    data.sequence.iter P CUR
    assert_perf 500 500 'data.sequence.next CUR n' 'next'
}
