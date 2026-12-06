# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.sequence
. "$TEST_ROOT/test/unit/data/sequence/_helpers.sh"

test_counts_up_by_one_by_default() {
    data.sequence.new S 1 5; rc=$?
    assert_eq 0 "$rc"
    walk S
    assert_eq '1 2 3 4 5 ' "$W"
}

test_counts_up_by_a_step() {
    data.sequence.new S 1 10 3
    walk S
    assert_eq '1 4 7 10 ' "$W"
}

test_the_end_is_included_only_when_the_step_lands_on_it() {
    data.sequence.new S 1 10 4
    walk S
    assert_eq '1 5 9 ' "$W"
}

test_counts_down_with_a_negative_step() {
    data.sequence.new S 10 1 -3
    walk S
    assert_eq '10 7 4 1 ' "$W"
    data.sequence.new S 10 1 -4
    walk S
    assert_eq '10 6 2 ' "$W"
}

test_the_default_step_is_always_1() {
    data.sequence.new S 5 1                 # a count down needs a negative step, as in seq(1)
    walk S
    assert_eq '' "$W" "empty, not 5 4 3 2 1"
}

test_negative_numbers_and_zero() {
    data.sequence.new S -5 5 5
    walk S
    assert_eq '-5 0 5 ' "$W"
    data.sequence.new S -3 -1
    walk S
    assert_eq '-3 -2 -1 ' "$W"
    data.sequence.new S -1 -5 -2
    walk S
    assert_eq '-1 -3 -5 ' "$W"
}

test_one_number_when_start_equals_end() {
    data.sequence.new S 7 7
    walk S
    assert_eq '7 ' "$W"
    data.sequence.new S 7 7 -1
    walk S
    assert_eq '7 ' "$W"
}

test_start_past_end_is_an_empty_sequence() {
    data.sequence.new S 3 1; rc=$?
    assert_eq 0 "$rc" "empty is not an error"
    walk S
    assert_eq '' "$W"
    data.sequence.new S 1 3 -1
    walk S
    assert_eq '' "$W"
}

test_leading_zeros_are_decimal_and_a_plus_is_dropped() {
    data.sequence.new S 08 +12 02
    walk S
    assert_eq '8 10 12 ' "$W" "08 is 8, not a bad octal number"
    data.sequence.new S 007 009
    walk S
    assert_eq '7 8 9 ' "$W"
}

test_minus_zero_is_zero() {
    data.sequence.new S -0 2
    walk S
    assert_eq '0 1 2 ' "$W"
    data.sequence.new S -2 -0
    walk S
    assert_eq '-2 -1 0 ' "$W"
}

test_18_digit_numbers_are_accepted() {
    data.sequence.new S 999999999999999997 999999999999999999; rc=$?
    assert_eq 0 "$rc"
    walk S
    assert_eq '999999999999999997 999999999999999998 999999999999999999 ' "$W"
    data.sequence.new S -999999999999999999 -999999999999999998
    walk S
    assert_eq '-999999999999999999 -999999999999999998 ' "$W"
    data.sequence.new S 000000000000000000000005 7        # zeros do not count towards the 18 digits
    walk S
    assert_eq '5 6 7 ' "$W"
}

test_19_digit_numbers_are_status_2() {
    data.sequence.new S 1 3
    data.sequence.new S 1 1234567890123456789; assert_eq 2 $?
    data.sequence.new S 1234567890123456789 1; assert_eq 2 $?
    data.sequence.new S 1 5 1234567890123456789; assert_eq 2 $?
    data.sequence.new S -1234567890123456789 1; assert_eq 2 $?
    walk S
    assert_eq '1 2 3 ' "$W" "S is left alone"
}

test_a_big_range_is_three_numbers() {
    data.sequence.new S 1 1000000000000000000 ; assert_eq 2 $?        # 19 digits
    data.sequence.new S 1 999999999999999999; assert_eq 0 $?
    assert_ok 'test ${#S} -lt 50'
}

test_not_an_integer_is_status_2_and_S_is_left_alone() {
    data.sequence.new S 1 3
    for v in '' abc 1.5 1e3 --1 +- + - ' 1' '1 ' '1 2' 0x10 '١٢٣' '1_0' '$(touch pwned)' '`touch pwned`' '*' '1;ls'; do
        data.sequence.new S "$v" 5; assert_eq 2 $? "START [$v]"
        data.sequence.new S 1 "$v"; assert_eq 2 $? "END [$v]"
        data.sequence.new S 1 5 "$v"; assert_eq 2 $? "STEP [$v]"
    done
    walk S
    assert_eq '1 2 3 ' "$W"
    if [ -e pwned ]; then fail "a number was executed"; fi
}

test_a_step_of_0_is_status_2() {
    data.sequence.new S 1 3
    for z in 0 -0 +0 00 000; do
        data.sequence.new S 1 5 "$z"; assert_eq 2 $? "STEP $z"
    done
    walk S
    assert_eq '1 2 3 ' "$W"
}

test_replaces_an_existing_sequence() {
    data.sequence.new S 1 3
    data.sequence.new S 10 12
    walk S
    assert_eq '10 11 12 ' "$W"
}

test_replaces_any_variable_of_that_name() {
    S='some text'
    data.sequence.new S 1 2; assert_eq 0 $?
    walk S
    assert_eq '1 2 ' "$W"
}

test_prints_nothing() {
    run 'data.sequence.new S 1 3'
    assert_eq 0 "$RC"
    assert_empty "$OUT" "a sequence is data, not output"
}

test_leaves_no_variables_behind() {
    data.sequence.new S 1 3
    data.sequence.new S 1 x
    assert_no_vars __dsw_
    assert_no_vars __dsq_
}

test_bad_arguments() {
    assert_rc 2 'data.sequence.new'
    assert_rc 2 'data.sequence.new S'
    assert_rc 2 'data.sequence.new S 1'
    assert_rc 2 'data.sequence.new S 1 2 3 4'
    assert_rc 2 "data.sequence.new 'bad name' 1 2"
    assert_rc 2 "data.sequence.new 1S 1 2"
    assert_rc 2 "data.sequence.new 'S;ls' 1 2"
    assert_rc 2 "data.sequence.new '' 1 2"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # 33 us in dash, 63 to 79 in the others (measured): three data.sequence._int calls and one retvar
    assert_perf 500 500 'data.sequence.new S 1 100 3' 'new'
}
