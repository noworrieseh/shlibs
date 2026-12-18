# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map

test_visits_every_pair_once() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    out=
    data.map.iter M CUR
    while data.map.next CUR k v; do out="$out$k=$v "; done
    case $out in *"a=1 "*) ;; *) fail "a=1 missing in: $out" ;; esac
    case $out in *"b=2 "*) ;; *) fail "b=2 missing in: $out" ;; esac
    case $out in *"c=3 "*) ;; *) fail "c=3 missing in: $out" ;; esac
    assert_eq 12 "${#out}" "three pairs of four characters, nothing twice"
}

test_status_while_walking() {
    data.map.global M; data.map.set M only 1
    data.map.iter M CUR
    assert_rc 0 'data.map.next CUR k v'
    assert_eq only "$k"; assert_eq 1 "$v"
    assert_rc 1 'data.map.next CUR k v'              # no more
    assert_rc 2 'data.map.next CUR k v'              # the cursor was dropped at the end
}

test_exhausted_cursor_leaves_nothing() {
    data.map.global M; data.map.set M a 1 b 2
    data.map.iter M CUR
    while data.map.next CUR k v; do :; done
    assert_no_vars CUR
}

test_variables_are_left_alone_at_the_end() {
    data.map.global M; data.map.set M a 1
    data.map.iter M CUR
    data.map.next CUR k v
    k=keep; v=keep
    data.map.next CUR k v
    assert_eq keep "$k"; assert_eq keep "$v"
}

test_empty_value_and_empty_map() {
    data.map.global M; data.map.set M e ''
    data.map.iter M CUR
    assert_rc 0 'data.map.next CUR k v'
    assert_eq e "$k"; assert_eq '' "$v"
    data.map.global E
    data.map.iter E CUR2
    assert_rc 1 'data.map.next CUR2 k v'
}

# white space, command substitution, quotes, brackets, glob and zsh subscript characters, a leading
# dash, a tab and a newline in the keys
test_hostile_keys_round_trip() {
    set -- 'sp ace' '$(touch pwned)' 'q"uo'"'"'te' 'br]acket' '*' '@' '-lead' '(i)x' 'tab	tab' 'new
line'
    HK_N=$#
    data.map.global M
    for key in "$@"; do data.map.set M "$key" "v:$key"; done
    data.map.global S
    n=0; bad=0
    data.map.iter M CUR
    while data.map.next CUR k v; do
        n=$((n + 1))
        [ "$v" = "v:$k" ] || bad=$((bad + 1))
        data.map.set S "$k" 1
    done
    assert_eq "$HK_N" "$n" "every key visited"
    assert_eq 0 "$bad" "every value matches its key"
    for key in "$@"; do assert_ok 'data.map.has S "$key"' "visited: $key"; done
    if [ -e pwned ]; then fail "a key was executed"; fi
}

test_deleted_before_its_turn_is_skipped() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    data.map.iter M CUR
    data.map.next CUR k v
    first=$k
    for x in a b c; do [ "$x" = "$first" ] || data.map.delete M "$x"; done
    assert_rc 1 'data.map.next CUR k v'
}

test_added_after_iter_is_not_visited() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    data.map.iter M CUR
    data.map.set M zzz 9
    n=0; seen=
    while data.map.next CUR k v; do n=$((n + 1)); seen="$seen$k "; done
    assert_eq 3 "$n"
    case $seen in *zzz*) fail "zzz was visited" ;; esac
}

test_value_changed_before_its_turn_is_current() {
    data.map.global M; data.map.set M a 1
    data.map.iter M CUR
    data.map.set M a 2
    data.map.next CUR k v
    assert_eq 2 "$v"
}

test_loop_runs_in_the_current_shell() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    total=0
    data.map.iter M CUR
    while data.map.next CUR k v; do total=$((total + v)); done
    assert_eq 6 "$total"
}

test_break_then_iterfree() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    data.map.iter M CUR
    while data.map.next CUR k v; do break; done
    data.map.iterfree CUR
    assert_no_vars CUR
}

test_two_cursors_are_independent() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    n=0
    data.map.iter M OUTER
    while data.map.next OUTER k1 v1; do
        data.map.iter M INNER
        while data.map.next INNER k2 v2; do n=$((n + 1)); done
    done
    assert_eq 9 "$n"
}

test_two_maps() {
    data.map.global A; data.map.global B
    data.map.set A x 1; data.map.set B y 2 z 3
    data.map.iter A CA; data.map.iter B CB
    data.map.next CA ka va; data.map.next CB kb vb
    assert_eq x "$ka"; assert_eq 1 "$va"
    case $kb in y|z) ;; *) fail "kb is $kb" ;; esac
}

test_bad_arguments() {
    data.map.global M; data.map.set M a 1
    assert_rc 2 'data.map.next'
    assert_rc 2 'data.map.next CUR k'
    assert_rc 2 'data.map.next CUR k v'              # no such cursor
    data.map.iter M CUR
    assert_rc 2 "data.map.next CUR 'bad name' v"
    assert_rc 2 "data.map.next CUR k 'bad name'"
    assert_rc 2 "data.map.next 'bad name' k v"
    assert_rc 2 'data.map.next CUR k v extra'
}

# the result would replace the cursor, and the walk would stop moving
test_the_cursor_cannot_also_be_a_result_variable() {
    data.map.global M; data.map.set M a 1
    data.map.iter M CUR
    assert_rc 2 'data.map.next CUR CUR v'
    assert_rc 2 'data.map.next CUR k CUR'
    assert_rc 2 'data.map.next CUR CUR CUR'
    data.map.next CUR k v
    assert_eq a "$k" "the refused calls moved nothing"; assert_eq 1 "$v"
    assert_rc 1 'data.map.next CUR k v'
}

test_map_undeclared_since_iter() {
    data.map.global M; data.map.set M a 1 b 2
    data.map.iter M CUR
    data.map.undeclare M
    assert_rc 2 'data.map.next CUR k v'
    data.map.iterfree CUR
}

test_works_when_ksh_arrays_is_set() {
    skip_on "bash bash3 dash ksh" "ksh_arrays is a zsh option" && return 0
    data.map.global M; data.map.set M alpha 1 beta 2
    setopt localoptions ksh_arrays
    n=0
    data.map.iter M CUR
    while data.map.next CUR k v; do n=$((n + 1)); done
    assert_eq 2 "$n"
}

# ---- performance ------------------------------------------------------------

# One call is about 60 us in bash 5.3 and 45 in zsh (native key list and map read directly, see
# "Cursors" in lib/data/map/DESIGN.md); bash 3.2 and dash run the portable default (105 and 55 us).
# The map is larger than the calls timed, so the cursor does not run out.
test_perf() {
    data.map.global P; i=0; while [ "$i" -lt 1000 ]; do data.map.set P "k$i" "v$i"; i=$((i + 1)); done
    data.map.iter P CUR
    case $TEST_SHELL in
        bash3) _budget=500 ;;
        *) _budget=250 ;;
    esac
    assert_perf "$_budget" 100 'data.map.next CUR k v' 'next'
}
