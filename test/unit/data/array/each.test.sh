# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

# Callbacks are called as: FUNC ARG... INDEX VALUE
collect() { E_OUT="$E_OUT$1:$2=$3 "; }                  # ARG INDEX VALUE
plain() { E_OUT="$E_OUT$1=$2 "; }                       # INDEX VALUE (no ARG)
count() { E_N=$((E_N + 1)); }
argc() { E_ARGC="$E_ARGC$# "; }
stop_at_b() { E_OUT="$E_OUT$2 "; [ "$2" != b ] || return 7; }
fail_first() { E_N=$((E_N + 1)); return 1; }
__tt_each_cb() { E_OUT="$E_OUT$1+$2=$3 "; }            # reached as the public name tt.each.cb
inner() { E_N=$((E_N + 1)); }
outer() { data.array.each "$1" inner; }
undeclare_it() { E_N=$((E_N + 1)); data.array.undeclare "$1"; }
append_once() { E_N=$((E_N + 1)); [ "$E_N" -ne 1 ] || data.array.append "$1" c; }
sum() { E_SUM=$((E_SUM + $2)); }                         # INDEX VALUE
compare() {                                             # ARG=array INDEX VALUE: VALUE is the array's own
    data.array.get "$1" "$2" E_W
    [ "$3" = "$E_W" ] || E_BAD=$((E_BAD + 1))
    [ "$2" = "$E_N" ] || E_BAD=$((E_BAD + 1))          # the indexes arrive in order, from 0
    E_N=$((E_N + 1))
}

test_visits_every_element_in_order() {
    data.array.global A a b c
    E_OUT=
    data.array.each A plain; rc=$?
    assert_eq 0 "$rc"
    assert_eq '0=a 1=b 2=c ' "$E_OUT"
}

test_args_come_first() {
    data.array.global A a b
    E_OUT=
    data.array.each A collect P
    assert_eq 'P:0=a P:1=b ' "$E_OUT"
}

test_more_than_one_arg() {
    data.array.global A x y
    E_ARGC=
    data.array.each A argc one two three
    assert_eq '5 5 ' "$E_ARGC" "three ARGs, the index and the value"
    E_ARGC=
    data.array.each A argc
    assert_eq '2 2 ' "$E_ARGC" "no ARG: just the index and the value"
}

test_empty_array_never_calls() {
    data.array.global E
    E_N=0
    data.array.each E count; rc=$?
    assert_eq 0 "$rc"
    assert_eq 0 "$E_N"
}

test_status_of_func_stops_the_loop() {
    data.array.global A a b c d
    E_OUT=
    data.array.each A stop_at_b; rc=$?
    assert_eq 7 "$rc" "the status of FUNC"
    assert_eq 'a b ' "$E_OUT" "c and d are not visited"
}

test_status_1_of_func_is_returned_as_1() {
    data.array.global A a b
    E_N=0
    data.array.each A fail_first; rc=$?
    assert_eq 1 "$rc"
    assert_eq 1 "$E_N"
}

test_public_dotted_name() {
    data.array.global A a b
    E_OUT=
    data.array.each A tt.each.cb X; rc=$?
    assert_eq 0 "$rc"
    assert_eq 'X+0=a X+1=b ' "$E_OUT"
}

test_awkward_elements_round_trip() {
    set -- 'a  b' '' "x
y" '*' '$(touch pwned)' "q'uote" 'dq"' '-lead' '@' '[1]' ' ' '\n'
    E_COUNT=$#
    data.array.global A "$@"
    E_N=0; E_BAD=0
    data.array.each A compare A
    assert_eq "$E_COUNT" "$E_N" "every element visited"
    assert_eq 0 "$E_BAD" "index and value match the array"
    if [ -e pwned ]; then fail "an element was executed"; fi
}

test_awkward_args_arrive_whole() {
    data.array.global A v
    E_ARGC=
    data.array.each A argc 'two words' '' '*' '$(touch pwned)'
    assert_eq '6 ' "$E_ARGC" "four ARGs, the index and the value"
    if [ -e pwned ]; then fail "an ARG was executed"; fi
}

test_empty_elements_are_visited() {
    data.array.global A '' x ''
    E_N=0
    data.array.each A count
    assert_eq 3 "$E_N"
}

test_func_runs_in_the_current_shell() {
    data.array.global A 1 2 3
    E_SUM=0
    data.array.each A sum
    assert_eq 6 "$E_SUM"
}

test_nested_on_the_same_array() {
    data.array.global A a b c
    E_N=0
    data.array.each A outer A
    assert_eq 9 "$E_N" "3 outer elements, each running a 3-element walk"
}

test_nested_on_two_arrays() {
    data.array.global A a b; data.array.global B x y z
    E_N=0
    data.array.each A outer B
    assert_eq 6 "$E_N"
}

# the array is read live (see data.array.next)
test_element_appended_during_the_walk_is_visited() {
    data.array.global A a b
    E_N=0
    data.array.each A append_once A
    assert_eq 3 "$E_N"
}

test_array_undeclared_during_the_walk_is_status_2() {
    data.array.global A a b c
    E_N=0
    data.array.each A undeclare_it A; rc=$?
    assert_eq 2 "$rc"
    assert_eq 1 "$E_N" "stopped at the first element"
}

test_leaves_nothing_behind() {
    data.array.global A a b
    data.array.each A count
    data.array.each A fail_first
    assert_no_vars __dae_
    assert_no_vars __data_array_each
}

test_missing_func_is_status_2_and_calls_nothing() {
    data.array.global A a
    assert_rc 2 'data.array.each A no_such_function_xyz'
    assert_rc 2 'data.array.each A no.such.function.xyz'
}

test_a_command_is_a_func_too() {
    data.array.global A a b
    assert_rc 0 'data.array.each A true'
}

test_bad_arguments() {
    data.array.global A a
    assert_rc 2 'data.array.each'
    assert_rc 2 'data.array.each A'
    assert_rc 2 'data.array.each nosucharray count'       # unset
    assert_rc 2 "data.array.each 'bad name' count"
    for f in '' '.x' 'x.' 'a..b' '1f' 'f;ls' 'a b'; do assert_rc 2 "data.array.each A '$f'" "[$f]"; done
    E_SCALAR=hello
    assert_rc 2 'data.array.each E_SCALAR count'          # an ordinary variable is not an array
    data.map.global NOTARRAY
    assert_rc 2 'data.array.each NOTARRAY count'          # nor is a map
}

test_works_when_ksh_arrays_is_set() {
    skip_on "bash bash3 sh" "ksh_arrays is a zsh option" && return 0
    data.array.global A alpha beta
    setopt localoptions ksh_arrays
    E_OUT=
    data.array.each A plain
    assert_eq '0=alpha 1=beta ' "$E_OUT"
}

# ---- performance ------------------------------------------------------------

# One call over 10 elements costs 871 us in bash 5.3, 861 in bash 3.2, 546 in zsh, 619 in dash (measured):
# about 55 to 85 us an element, that of data.array.next plus the call.  The budget is about 4 times the
# slowest, so a fork per element (about 750 us each) would fail it.
test_perf() {
    data.array.global P a b c d e f g h i j
    assert_perf 5000 50 'data.array.each P true' 'each of 10 elements'
}
