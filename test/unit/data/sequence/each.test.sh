# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.sequence
# import: data.array
. "$TEST_ROOT/test/unit/data/sequence/_helpers.sh"

# Callbacks are called as: FUNC ARG... NUMBER
collect() { E_OUT="$E_OUT$1:$2 "; }                     # ARG NUMBER
plain() { E_OUT="$E_OUT$1 "; }                          # NUMBER (no ARG)
count() { E_N=$((E_N + 1)); }
argc() { E_ARGC="$E_ARGC$# "; }
stop_at_3() { E_OUT="$E_OUT$1 "; [ "$1" != 3 ] || return 7; }
fail_first() { E_N=$((E_N + 1)); return 1; }
__tt_each_cb() { E_OUT="$E_OUT$1+$2 "; }               # reached as the public name tt.each.cb
inner() { E_N=$((E_N + 1)); }
outer() { data.sequence.each "$1" inner; }
sum() { E_SUM=$((E_SUM + $1)); }
replace_it() { E_N=$((E_N + 1)); data.sequence.new "$1" 100 200; }
unset_it() { E_N=$((E_N + 1)); unset "$1"; }
stop_at_third() { E_N=$((E_N + 1)); [ "$E_N" -lt 3 ] || return 9; }

test_visits_every_number_in_order() {
    data.sequence.new S 1 10 3
    E_OUT=
    data.sequence.each S plain; rc=$?
    assert_eq 0 "$rc"
    assert_eq '1 4 7 10 ' "$E_OUT"
}

test_counts_down() {
    data.sequence.new S 10 1 -3
    E_OUT=
    data.sequence.each S plain
    assert_eq '10 7 4 1 ' "$E_OUT"
}

test_negative_numbers() {
    data.sequence.new S -5 5 5
    E_OUT=
    data.sequence.each S plain
    assert_eq '-5 0 5 ' "$E_OUT"
}

same_as_a_cursor() {                # START END STEP: each and a cursor give the same numbers
    data.sequence.new S "$1" "$2" "$3"
    walk S
    E_OUT=
    data.sequence.each S plain
    assert_eq "$W" "$E_OUT" "[$1 $2 $3]"
}

test_the_same_numbers_as_a_cursor() {
    same_as_a_cursor 1 10 3
    same_as_a_cursor 10 1 -3
    same_as_a_cursor -7 7 4
    same_as_a_cursor 3 -3 -2
    same_as_a_cursor 5 5 1
    same_as_a_cursor 1 0 1
    same_as_a_cursor 0 1 -1
}

test_args_come_first() {
    data.sequence.new S 1 2
    E_OUT=
    data.sequence.each S collect P
    assert_eq 'P:1 P:2 ' "$E_OUT"
}

test_more_than_one_arg() {
    data.sequence.new S 1 2
    E_ARGC=
    data.sequence.each S argc one two three
    assert_eq '4 4 ' "$E_ARGC" "three ARGs and the number"
    E_ARGC=
    data.sequence.each S argc
    assert_eq '1 1 ' "$E_ARGC" "no ARG: just the number"
}

test_awkward_args_arrive_whole() {
    data.sequence.new S 1 1
    E_ARGC=
    data.sequence.each S argc 'two words' '' '*' '$(touch pwned)' "q'uote"
    assert_eq '6 ' "$E_ARGC" "five ARGs and the number"
    if [ -e pwned ]; then fail "an ARG was executed"; fi
}

test_empty_sequence_never_calls() {
    data.sequence.new S 3 1
    E_N=0
    data.sequence.each S count; rc=$?
    assert_eq 0 "$rc"
    assert_eq 0 "$E_N"
}

test_one_number() {
    data.sequence.new S 7 7
    E_OUT=
    data.sequence.each S plain
    assert_eq '7 ' "$E_OUT"
}

test_status_of_func_stops_the_loop() {
    data.sequence.new S 1 5
    E_OUT=
    data.sequence.each S stop_at_3; rc=$?
    assert_eq 7 "$rc" "the status of FUNC"
    assert_eq '1 2 3 ' "$E_OUT" "4 and 5 are not visited"
}

test_status_1_of_func_is_returned_as_1() {
    data.sequence.new S 1 3
    E_N=0
    data.sequence.each S fail_first; rc=$?
    assert_eq 1 "$rc"
    assert_eq 1 "$E_N"
}

test_public_dotted_name() {
    data.sequence.new S 1 2
    E_OUT=
    data.sequence.each S tt.each.cb X; rc=$?
    assert_eq 0 "$rc"
    assert_eq 'X+1 X+2 ' "$E_OUT"
}

test_func_runs_in_the_current_shell() {
    data.sequence.new S 1 100
    E_SUM=0
    data.sequence.each S sum
    assert_eq 5050 "$E_SUM"
}

test_nested_on_the_same_sequence() {
    data.sequence.new S 1 3
    E_N=0
    data.sequence.each S outer S
    assert_eq 9 "$E_N" "3 outer numbers, each running a 3-number walk"
}

test_nested_on_two_sequences() {
    data.sequence.new A 1 2
    data.sequence.new B 1 3
    E_N=0
    data.sequence.each A outer B
    assert_eq 6 "$E_N"
}

# SEQ is read once, at the start
test_replacing_the_sequence_during_the_walk_does_not_change_it() {
    data.sequence.new S 1 3
    E_N=0
    data.sequence.each S replace_it S
    assert_eq 3 "$E_N" "the walk of 1 to 3, not of 100 to 200"
}

test_unsetting_the_sequence_during_the_walk_does_not_change_it() {
    data.sequence.new S 1 3
    E_N=0
    data.sequence.each S unset_it S; rc=$?
    assert_eq 0 "$rc"
    assert_eq 3 "$E_N"
}

# a generator: the sequence is never built, so a huge one costs nothing until FUNC stops the walk
test_a_sequence_with_a_billion_numbers_stops_early() {
    data.sequence.new S 1 1000000000
    E_N=0
    data.sequence.each S stop_at_third; rc=$?
    assert_eq 9 "$rc"
    assert_eq 3 "$E_N"
}

test_the_largest_numbers() {
    data.sequence.new S 999999999999999998 999999999999999999
    E_OUT=
    data.sequence.each S plain
    assert_eq '999999999999999998 999999999999999999 ' "$E_OUT"
    data.sequence.new S -1 -999999999999999999 -999999999999999999
    E_OUT=
    data.sequence.each S plain
    assert_eq '-1 ' "$E_OUT" "no wrap past the end"
}

test_leaves_nothing_behind() {
    data.sequence.new S 1 3
    data.sequence.each S count
    data.sequence.each S fail_first
    data.sequence.each S nosuchfunc_xyz
    assert_no_vars __dse_
    assert_no_vars __dss_
    assert_no_vars __dsq_
}

test_missing_func_is_status_2_and_calls_nothing() {
    data.sequence.new S 1 3
    assert_rc 2 'data.sequence.each S no_such_function_xyz'
    assert_rc 2 'data.sequence.each S no.such.function.xyz'
    data.sequence.new E 3 1
    assert_rc 2 'data.sequence.each E no_such_function_xyz'      # an empty sequence still reports the typo
}

test_a_command_is_a_func_too() {
    data.sequence.new S 1 3
    assert_rc 0 'data.sequence.each S true'
    assert_rc 1 'data.sequence.each S false'
}

test_not_a_sequence_is_status_2_and_calls_nothing() {
    E_N=0
    data.sequence.each NOSUCH count; assert_eq 2 $? "unset"
    PLAIN=hello; data.sequence.each PLAIN count; assert_eq 2 $? "text"
    P1='1 2'; data.sequence.each P1 count; assert_eq 2 $? "two numbers"
    P2='1 2 0'; data.sequence.each P2 count; assert_eq 2 $? "a step of 0"
    P3='01 2 1'; data.sequence.each P3 count; assert_eq 2 $? "a leading zero"
    P4='1 2 3 4'; data.sequence.each P4 count; assert_eq 2 $? "four numbers"
    P5='1 2 x'; data.sequence.each P5 count; assert_eq 2 $? "not a number"
    data.array.global ARR a b
    data.sequence.each ARR count; assert_eq 2 $? "an array"
    assert_eq 0 "$E_N"
}

test_bad_arguments() {
    data.sequence.new S 1 3
    assert_rc 2 'data.sequence.each'
    assert_rc 2 'data.sequence.each S'
    assert_rc 2 "data.sequence.each 'bad name' count"
    assert_rc 2 "data.sequence.each '' count"
    for f in '' '.x' 'x.' 'a..b' '1f' 'f;ls' 'a b'; do assert_rc 2 "data.sequence.each S '$f'" "[$f]"; done
}

test_works_when_ksh_arrays_is_set() {
    skip_on "bash bash3 dash" "ksh_arrays is a zsh option" && return 0
    data.sequence.new S 1 3
    setopt localoptions ksh_arrays
    E_OUT=
    data.sequence.each S plain
    assert_eq '1 2 3 ' "$E_OUT"
}

# ---- performance ------------------------------------------------------------

# One call over 10 numbers, with `true` as FUNC: 89 us in dash, 126 to 172 in the others (measured), 9 to
# 17 us a number (the call of FUNC, one addition and one comparison).  The budget is about 4 times the
# slowest shell, so a fork per number (about 750 us each) would fail it.
test_perf() {
    data.sequence.new P 1 10
    assert_perf 1000 50 'data.sequence.each P true' 'each of 10 numbers'
}
