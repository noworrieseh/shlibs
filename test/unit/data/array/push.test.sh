# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
# import: shell.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_pushes_one_element_onto_the_front() {
    data.array.declare a x
    data.array.push a y
    assert_eq "y|x|" "$(contents a)"
}

test_pushes_several_in_stack_order() {
    data.array.declare a
    data.array.push a 1 2 3
    assert_eq "3|2|1|" "$(contents a)"
}

test_pushes_onto_a_nonempty_stack() {
    data.array.declare a x y
    data.array.push a 1 2
    assert_eq "2|1|x|y|" "$(contents a)"
}

test_elements_with_spaces_newlines_and_empty_strings() {
    data.array.declare a
    data.array.push a 'a b' '' "x
y" '*'
    assert_eq "*|x
y||a b|" "$(contents a)"
}

test_pushing_nothing_changes_nothing() {
    data.array.declare a x
    assert_ok 'data.array.push a'
    assert_eq "x|" "$(contents a)"
}

test_push_to_an_undeclared_array_is_status_2() {
    data.array.global fresh
    data.array.undeclare fresh 2>/dev/null
    assert_rc 2 'data.array.push fresh one'
    assert_rc 1 'data.array.isarray fresh' "not created"
    data.array.global fresh; data.array.push fresh one
    assert_eq "one|" "$(contents fresh)" "after data.array.global"
}

test_bad_name_is_rejected() {
    assert_rc 2 "data.array.push 'bad name' x"
}

test_works_under_shell_compat() {
    f() { data.array.declare a p; data.array.push a q r; contents a; }
    assert_out "r|q|p|" 'shell.compat f'
}

# ksh_arrays is the zsh option that makes arrays 0-based; push.zsh must leave it as it found it.
test_works_when_ksh_arrays_is_set() {
    skip_on "bash bash3 dash ksh" "ksh_arrays is a zsh option" && return 0
    data.array.declare a x
    setopt localoptions ksh_arrays
    data.array.push a 1 2
    assert_eq "2|1|x|" "$(contents a)"
}

# a name that is not an array (a scalar, a map, nothing) is refused with status 2 and left alone, as in
# every shell; data.map.* refuses a non-map the same way
test_not_an_array_is_status_2() {
    data.array.isarray naa_src || data.array.global naa_src 1
    naa_s=keep; data.map.ismap naa_m || data.map.global naa_m; data.map.set naa_m 0 zero
    assert_rc 2 'data.array.push naa_s v' "scalar"
    assert_eq keep "$naa_s" "scalar unchanged"
    assert_rc 2 'data.array.push naa_m v' "map"
    data.map.get naa_m 0 naa_v; assert_eq zero "$naa_v" "map unchanged"
    assert_rc 2 'data.array.push naa_unset v' "unset"
}

test_argument_count() {
    data.array.global ac_A
    data.array.fill ac_A a b
    assert_rc 2 'data.array.push' "too few"
    assert_eq "a|b|" "$(contents ac_A)" "unchanged"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a
    # Pushing to the front moves every existing element up; the sh default does it one variable at a
    # time.  Measured alone: 132 us in bash 5, 190 in bash 3.2, 88 in zsh, 1117 in sh (500 calls,
    # growing array).  The budget is about four times those figures.
    case $TEST_SHELL in
        dash) _budget=5000 ;;
        *)  _budget=500 ;;
    esac
    assert_perf "$_budget" 500 'data.array.push a x'
}
