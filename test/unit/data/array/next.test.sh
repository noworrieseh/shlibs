# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array

test_visits_every_element_in_order() {
    data.array.global A a b c
    out=
    data.array.iter A CUR
    while data.array.next CUR i v; do out="$out$i=$v "; done
    assert_eq '0=a 1=b 2=c ' "$out"
}

test_status_while_walking() {
    data.array.global A only
    data.array.iter A CUR
    assert_rc 0 'data.array.next CUR i v'
    assert_eq 0 "$i"; assert_eq only "$v"
    assert_rc 1 'data.array.next CUR i v'             # no more
    assert_rc 2 'data.array.next CUR i v'             # the cursor was dropped at the end
}

test_exhausted_cursor_leaves_nothing() {
    data.array.global A a b
    data.array.iter A CUR
    while data.array.next CUR i v; do :; done
    assert_no_vars CUR
}

test_variables_are_left_alone_at_the_end() {
    data.array.global A a
    data.array.iter A CUR
    data.array.next CUR i v
    i=keep; v=keep
    data.array.next CUR i v
    assert_eq keep "$i"; assert_eq keep "$v"
}

test_empty_array() {
    data.array.global E
    data.array.iter E CUR
    assert_rc 1 'data.array.next CUR i v'
    assert_no_vars CUR
}

test_awkward_elements_round_trip() {
    set -- 'a  b' '' "x
y" '*' '$(touch pwned)' "q'uote" 'dq"' '-lead' '@' '[1]'
    N=$#
    data.array.global A "$@"
    n=0; bad=0
    data.array.iter A CUR
    while data.array.next CUR i v; do
        data.array.get A "$i" w
        [ "$i" = "$n" ] || bad=$((bad + 1))
        [ "$v" = "$w" ] || bad=$((bad + 1))
        n=$((n + 1))
    done
    assert_eq "$N" "$n" "every element visited"
    assert_eq 0 "$bad" "index and value match the array"
    if [ -e pwned ]; then fail "an element was executed"; fi
}

test_empty_string_element_is_visited() {
    data.array.global A '' x ''
    n=0
    data.array.iter A CUR
    while data.array.next CUR i v; do n=$((n + 1)); done
    assert_eq 3 "$n"
}

test_loop_runs_in_the_current_shell() {
    data.array.global A 1 2 3
    total=0
    data.array.iter A CUR
    while data.array.next CUR i v; do total=$((total + v)); done
    assert_eq 6 "$total"
}

# the array is read live: its length is looked at on every call
test_element_appended_during_the_walk_is_visited() {
    data.array.global A a b
    n=0
    data.array.iter A CUR
    while data.array.next CUR i v; do
        n=$((n + 1))
        [ "$n" -ne 1 ] || data.array.append A c
    done
    assert_eq 3 "$n"
}

test_value_changed_before_its_turn_is_current() {
    data.array.global A a b
    data.array.iter A CUR
    data.array.next CUR i v
    data.array.set A 1 changed
    data.array.next CUR i v
    assert_eq 1 "$i"; assert_eq changed "$v"
}

test_removing_an_element_shifts_the_later_ones() {
    data.array.global A a b c
    data.array.iter A CUR
    data.array.next CUR i v                           # a (0)
    data.array.remove_at A 0
    data.array.next CUR i v                           # position 1 is now c
    assert_eq 1 "$i"; assert_eq c "$v"
    assert_rc 1 'data.array.next CUR i v'
}

test_break_then_iterfree() {
    data.array.global A a b c
    data.array.iter A CUR
    while data.array.next CUR i v; do break; done
    data.array.iterfree CUR
    assert_no_vars CUR
}

test_two_cursors_are_independent() {
    data.array.global A a b c
    n=0
    data.array.iter A OUTER
    while data.array.next OUTER i1 v1; do
        data.array.iter A INNER
        while data.array.next INNER i2 v2; do n=$((n + 1)); done
    done
    assert_eq 9 "$n"
}

test_two_arrays() {
    data.array.global A x; data.array.global B y z
    data.array.iter A CA; data.array.iter B CB
    data.array.next CA ia va; data.array.next CB ib vb
    assert_eq x "$va"; assert_eq y "$vb"
    data.array.next CB ib vb
    assert_eq 1 "$ib"; assert_eq z "$vb"
}

test_bad_arguments() {
    data.array.global A a
    assert_rc 2 'data.array.next'
    assert_rc 2 'data.array.next CUR i'
    assert_rc 2 'data.array.next CUR i v'             # no such cursor
    data.array.iter A CUR
    assert_rc 2 "data.array.next CUR 'bad name' v"
    assert_rc 2 "data.array.next CUR i 'bad name'"
    assert_rc 2 "data.array.next 'bad name' i v"
    assert_rc 2 'data.array.next CUR i v extra'
}

# the result would replace the cursor, and the walk would stop moving
test_the_cursor_cannot_also_be_a_result_variable() {
    data.array.global A a b
    data.array.iter A CUR
    assert_rc 2 'data.array.next CUR CUR v'
    assert_rc 2 'data.array.next CUR i CUR'
    assert_rc 2 'data.array.next CUR CUR CUR'
    data.array.next CUR i v
    assert_eq 0 "$i" "the refused calls moved nothing"; assert_eq a "$v"
    data.array.next CUR i v
    assert_eq 1 "$i"; assert_eq b "$v"
}

test_array_undeclared_since_iter() {
    data.array.global A a b
    data.array.iter A CUR
    data.array.undeclare A
    assert_rc 2 'data.array.next CUR i v'
    data.array.iterfree CUR
}

test_works_when_ksh_arrays_is_set() {
    skip_on "bash bash3 dash ksh" "ksh_arrays is a zsh option" && return 0
    data.array.global A alpha beta
    setopt localoptions ksh_arrays
    out=
    data.array.iter A CUR
    while data.array.next CUR i v; do out="$out$i=$v "; done
    assert_eq '0=alpha 1=beta ' "$out"
}

# ---- performance ------------------------------------------------------------

# One call: 59 us in bash 5.3, 49 in bash 3.2, 38 in zsh, 45 in dash (measured).  The array is longer
# than the calls timed, so the cursor does not run out.
test_perf() {
    data.array.global P; i=0; while [ "$i" -lt 1000 ]; do data.array.append P "v$i"; i=$((i + 1)); done
    data.array.iter P CUR
    assert_perf 250 100 'data.array.next CUR i v' 'next'
}
