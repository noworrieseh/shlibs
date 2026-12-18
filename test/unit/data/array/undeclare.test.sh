# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_array_is_gone() {
    data.array.declare a 1 2 3
    data.array.undeclare a
    assert_rc 1 'data.array.isarray a'
}

test_no_variable_is_left() {
    data.array.declare UNDQ 1 2 3 "a b"
    data.array.pop UNDQ v
    data.array.undeclare UNDQ
    assert_no_vars UNDQ
}

test_can_be_declared_again() {
    data.array.declare a 1 2
    data.array.undeclare a
    data.array.declare a 7
    assert_eq "7|" "$(contents a)"
}

test_other_arrays_untouched() {
    data.array.declare a 1; data.array.declare b 2
    data.array.undeclare a
    assert_eq "2|" "$(contents b)"
}

test_undeclaring_something_that_is_not_an_array_is_status_2() {
    assert_rc 2 'data.array.undeclare neverdeclared'
    _s=keep; assert_rc 2 'data.array.undeclare _s'; assert_eq keep "$_s" "a scalar is not unset"
}

test_bad_name_is_rejected() {
    assert_rc 2 "data.array.undeclare 'bad name'"
}

test_argument_count() {
    assert_rc 2 'data.array.undeclare' "no NAME"
}

test_several_arrays() {
    data.array.declare UNQ1 1 2; data.array.declare UNQ2 3; data.array.declare UNQ3
    data.array.declare keep 9
    data.array.undeclare UNQ1 UNQ2 UNQ3
    assert_rc 1 'data.array.isarray UNQ1'
    assert_rc 1 'data.array.isarray UNQ2'
    assert_rc 1 'data.array.isarray UNQ3'
    assert_no_vars UNQ1
    assert_no_vars UNQ2
    assert_no_vars UNQ3
    assert_eq "9|" "$(contents keep)" "other arrays untouched"
}

test_status_of_several_arrays_is_0() {
    data.array.declare a 1; data.array.declare b 2
    data.array.undeclare a b
    assert_eq 0 "$?"
}

test_a_bad_name_among_several_removes_nothing() {
    data.array.declare a 1 2; data.array.declare b 3
    data.array.undeclare a neverdeclared b
    assert_eq 2 "$?" "not an array"
    assert_eq "1|2|" "$(contents a)" "a unchanged"
    assert_eq "3|" "$(contents b)" "b unchanged"
    _s=keep
    data.array.undeclare a _s b
    assert_eq 2 "$?" "a scalar"
    assert_eq keep "$_s"
    assert_eq "1|2|" "$(contents a)" "a unchanged"
    data.array.undeclare a 'bad name' b
    assert_eq 2 "$?" "bad name"
    assert_eq "3|" "$(contents b)" "b unchanged"
}

test_a_name_given_twice() {
    data.array.declare a 1 2
    data.array.undeclare a a
    assert_eq 0 "$?"
    assert_rc 1 'data.array.isarray a'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=250 ;;   # emulated: element by element
        *)  _budget=100 ;;
    esac
    assert_perf "$_budget" 200 'data.array.declare a 1 2 3; data.array.undeclare a' 'declare 3 + undeclare'
}
