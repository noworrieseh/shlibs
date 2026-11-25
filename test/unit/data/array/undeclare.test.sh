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
    data.array.global ac_A
    data.array.fill ac_A a b
    assert_rc 2 'data.array.undeclare' "too few"
    assert_rc 2 'data.array.undeclare ac_A x' "too many"
    assert_eq "a|b|" "$(contents ac_A)" "unchanged"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=250 ;;   # emulated: element by element
        *)  _budget=100 ;;
    esac
    assert_perf "$_budget" 200 'data.array.declare a 1 2 3; data.array.undeclare a' 'declare 3 + undeclare'
}
