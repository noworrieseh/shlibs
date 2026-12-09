# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
# import: str.len
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

# Callbacks are called as: FUNC ARG... VALUE, and FUNC ARG... VALUE INDEX with --index
vals() { E_OUT="$E_OUT$1 "; }                          # VALUE
plain() { E_OUT="$E_OUT$2=$1 "; }                      # VALUE INDEX (--index)
collect() { E_OUT="$E_OUT$1:$3=$2 "; }                 # ARG VALUE INDEX (--index)
count() { E_N=$((E_N + 1)); }
argc() { E_ARGC="$E_ARGC$# "; }
stop_at_b() { E_OUT="$E_OUT$1 "; [ "$1" != b ] || return 7; }
fail_first() { E_N=$((E_N + 1)); return 1; }
__tt_each_cb() { E_OUT="$E_OUT$1+$3=$2 "; }            # reached as the public name tt.each.cb (--index)
inner() { E_N=$((E_N + 1)); }
outer() { data.array.each "$1" inner; }
undeclare_it() { E_N=$((E_N + 1)); data.array.undeclare "$1"; }
append_once() { E_N=$((E_N + 1)); [ "$E_N" -ne 1 ] || data.array.append "$1" c; }
sum() { E_SUM=$((E_SUM + $1)); }                         # VALUE
compare() {                                             # ARG=array VALUE INDEX (--index): VALUE is the array's own
    data.array.get "$1" "$3" E_W
    [ "$2" = "$E_W" ] || E_BAD=$((E_BAD + 1))
    [ "$3" = "$E_N" ] || E_BAD=$((E_BAD + 1))          # the indexes arrive in order, from 0
    E_N=$((E_N + 1))
}

test_visits_every_element_in_order() {
    data.array.global A a b c
    E_OUT=
    data.array.each A vals; rc=$?
    assert_eq 0 "$rc"
    assert_eq 'a b c ' "$E_OUT"
}

test_index_option_adds_the_index_after_the_value() {
    data.array.global A a b c
    E_OUT=
    data.array.each --index A plain; rc=$?
    assert_eq 0 "$rc"
    assert_eq '0=a 1=b 2=c ' "$E_OUT"
}

test_args_come_first() {
    data.array.global A a b
    E_OUT=
    data.array.each --index A collect P
    assert_eq 'P:0=a P:1=b ' "$E_OUT"
    E_OUT=
    data.array.each A vals P
    assert_eq 'P P ' "$E_OUT" "\$1 is the first ARG; the value follows the ARGs"
}

test_more_than_one_arg() {
    data.array.global A x y
    E_ARGC=
    data.array.each A argc one two three
    assert_eq '4 4 ' "$E_ARGC" "three ARGs and the value"
    E_ARGC=
    data.array.each A argc
    assert_eq '1 1 ' "$E_ARGC" "no ARG: just the value"
    E_ARGC=
    data.array.each --index A argc one two three
    assert_eq '5 5 ' "$E_ARGC" "--index: three ARGs, the value and the index"
    E_ARGC=
    data.array.each --index A argc
    assert_eq '2 2 ' "$E_ARGC" "--index, no ARG: the value and the index"
}

test_a_library_function_is_called_as_it_is() {
    data.array.global A a bb ccc
    E_OUT=$(data.array.each A str.len)
    assert_eq '1
2
3' "$E_OUT" "str.len VALUE prints each length"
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
    data.array.each --index A tt.each.cb X; rc=$?
    assert_eq 0 "$rc"
    assert_eq 'X+0=a X+1=b ' "$E_OUT"
}

test_awkward_elements_round_trip() {
    set -- 'a  b' '' "x
y" '*' '$(touch pwned)' "q'uote" 'dq"' '-lead' '@' '[1]' ' ' '\n' '--index'
    E_COUNT=$#
    data.array.global A "$@"
    E_N=0; E_BAD=0
    data.array.each --index A compare A
    assert_eq "$E_COUNT" "$E_N" "every element visited"
    assert_eq 0 "$E_BAD" "index and value match the array"
    if [ -e pwned ]; then fail "an element was executed"; fi
}

test_awkward_args_arrive_whole() {
    data.array.global A v
    E_ARGC=
    data.array.each A argc 'two words' '' '*' '$(touch pwned)'
    assert_eq '5 ' "$E_ARGC" "four ARGs and the value"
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
    data.array.each --index A fail_first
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
    assert_rc 2 'data.array.each --index'
    assert_rc 2 'data.array.each A'                      # a body: standard input here is /dev/null, empty
    assert_rc 2 'data.array.each nosucharray count'       # unset
    assert_rc 2 'data.array.each --index nosucharray count'
    assert_rc 2 "data.array.each 'bad name' count"
    assert_rc 2 'data.array.each A --index count'         # --index only comes first: here it is FUNC
    assert_rc 2 'data.array.each --index --index A count'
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
    data.array.each --index A plain
    assert_eq '0=alpha 1=beta ' "$E_OUT"
}

# ---- the body: a here-document run for each element ($1 VALUE, $2 INDEX with --index) ---------------------

count_in_the_caller() {                                 # state declared in the calling function
    local n=0
    data.array.each "$1" <<'EOF'
        n=$((n + 1))
EOF
    E_N=$n
}

test_body_visits_every_element_in_order() {
    data.array.global A a b c
    E_OUT=
    data.array.each A <<'EOF'
        E_OUT="$E_OUT$1:${2-none} "
EOF
    rc=$?
    assert_eq 0 "$rc"
    assert_eq 'a:none b:none c:none ' "$E_OUT" "\$1 the value, no \$2 without --index"
}

test_body_with_index() {
    data.array.global A a b c
    E_OUT=
    data.array.each --index A <<'EOF'
        E_OUT="$E_OUT$2=$1 "
EOF
    rc=$?
    assert_eq 0 "$rc"
    assert_eq '0=a 1=b 2=c ' "$E_OUT"
}

test_body_awkward_elements_round_trip() {
    set -- 'a  b' '' "x
y" '*' '$(touch pwned)' "q'uote" 'dq"' '-lead' '@' '[1]' ' ' '\n' '--index'
    E_COUNT=$#
    data.array.global A "$@"
    E_N=0; E_BAD=0
    data.array.each --index A <<'EOF'
        compare A "$1" "$2"
EOF
    assert_eq "$E_COUNT" "$E_N" "every element visited"
    assert_eq 0 "$E_BAD" "index and value match the array"
    if [ -e pwned ]; then fail "an element was executed"; fi
}

test_body_calls_a_public_name_with_its_own_arguments() {
    data.array.global A a 'b c' ''
    data.array.global B
    data.array.each A <<'EOF'
        data.array.append B "$1"
EOF
    rc=$?
    assert_eq 0 "$rc"
    data.array.length B E_N
    assert_eq 3 "$E_N"
    data.array.get B 1 E_W
    assert_eq 'b c' "$E_W"
}

test_body_status_stops_the_loop() {
    data.array.global A a b c
    E_OUT=
    data.array.each A <<'EOF'
        E_OUT="$E_OUT$1 "
        [ "$1" != b ]
EOF
    rc=$?
    assert_eq 1 "$rc" "the status of the body's last command"
    assert_eq 'a b ' "$E_OUT" "c is not visited"
}

test_body_if_keeps_the_loop_going() {
    data.array.global A a b c
    E_N=0
    data.array.each A <<'EOF'
        if [ "$1" = b ]; then E_N=$((E_N + 1)); fi
EOF
    rc=$?
    assert_eq 0 "$rc"
    assert_eq 1 "$E_N"
}

test_body_continue_break_and_return() {
    data.array.global A a b c d
    E_OUT=
    data.array.each A <<'EOF'
        if [ "$1" = b ]; then continue; fi
        if [ "$1" = d ]; then break; fi
        E_OUT="$E_OUT$1 "
EOF
    rc=$?
    assert_eq 0 "$rc" "break is status 0"
    assert_eq 'a c ' "$E_OUT"
    E_OUT=
    data.array.each A <<'EOF'
        E_OUT="$E_OUT$1 "
        if [ "$1" = b ]; then return 7; fi
EOF
    rc=$?
    assert_eq 7 "$rc" "return N is status N"
    assert_eq 'a b ' "$E_OUT"
}

test_body_state_in_the_caller() {
    data.array.global A a b c
    E_N=
    count_in_the_caller A
    assert_eq 3 "$E_N"
    if [ -n "${n+x}" ]; then fail "the caller's local n was left behind"; fi
}

# a body's own nested walk runs out (status 1 from next) without dropping the outer walk's cursor: bash
# reaches the caller's variable of the same name when a second function unsets it
test_body_nested_on_the_same_array() {
    data.array.global A a b c
    E_N=0
    data.array.each A <<'EOF'
        data.array.each A <<'IN'
E_N=$((E_N + 1))
IN
EOF
    rc=$?
    assert_eq 0 "$rc"
    assert_eq 9 "$E_N" "3 outer elements, each running a 3-element walk"
}

test_body_array_undeclared_during_the_walk_is_status_2() {
    data.array.global A a b c
    E_N=0
    data.array.each A <<'EOF'
        E_N=$((E_N + 1))
        data.array.undeclare A
EOF
    rc=$?
    assert_eq 2 "$rc"
    assert_eq 1 "$E_N"
}

test_body_with_local_is_status_2_and_never_runs() {
    data.array.global A a b
    E_N=0
    data.array.each A <<'EOF'
        E_N=$((E_N + 1))
        local x=1
EOF
    rc=$?
    assert_eq 2 "$rc"
    assert_eq 0 "$E_N"
    data.array.each A <<'EOF'
local
EOF
    rc=$?
    assert_eq 2 "$rc" "a bare local at the margin"
    data.array.each A <<'EOF'
        E_N=$((E_N + 1)); locally=1; echo local >/dev/null
EOF
    rc=$?
    assert_eq 0 "$rc" "only a line that starts with the word local"
}

test_body_that_does_not_parse_is_status_2_and_never_runs() {
    data.array.global A a
    E_N=0
    data.array.each A <<'EOF'
        E_N=$((E_N + 1))
        if then fi (
EOF
    rc=$?
    assert_eq 2 "$rc"
    assert_eq 0 "$E_N"
    if type __dae_chk >/dev/null 2>&1; then fail "the check's function was left behind"; fi
}

test_body_bad_arguments() {
    data.array.global A a
    assert_rc 2 'data.array.each A </dev/null' "no body"
    assert_rc 2 'data.array.each --index A </dev/null' "no body, --index"
    data.array.each A <<'EOF'
EOF
    rc=$?
    assert_eq 2 "$rc" "an empty here-document"
    data.array.each nosucharray <<'EOF'
        :
EOF
    rc=$?
    assert_eq 2 "$rc" "not an array"
}

test_body_leaves_nothing_behind() {
    data.array.global A a b
    data.array.each A <<'EOF'
        :
EOF
    data.array.each --index A <<'EOF'
        if [ "$1" = a ]; then break; fi
EOF
    assert_no_vars __dae_
    assert_no_vars __data_array_each
}

# ---- performance ------------------------------------------------------------

# One call over 10 elements costs 871 us in bash 5.3, 861 in bash 3.2, 546 in zsh, 619 in dash (measured,
# before --index and the body form; the loop now also tests which form runs, one [ -n ] or two an element):
# about 55 to 85 us an element, that of data.array.next plus the call.  The budget is about 4 times the
# slowest, so a fork per element (about 750 us each) would fail it.
test_perf() {
    data.array.global P a b c d e f g h i j
    assert_perf 5000 50 'data.array.each P true' 'each of 10 elements'
}

perf_body() {
    data.array.each P <<'EOF'
        :
EOF
}

# The body form adds one subshell a call (the syntax check, about 900 us where it forks: bash, zsh, dash;
# ksh93 does not fork for it) and an eval an element.  Not measured yet: the host was busy when it was
# written.  The budget is provisional, about 4 times an estimated 2 ms; set it from figures taken on an
# idle host (test/run.sh -v data.array.each).
test_perf_body() {
    data.array.global P a b c d e f g h i j
    assert_perf 8000 50 'perf_body' 'each body over 10 elements'
}
