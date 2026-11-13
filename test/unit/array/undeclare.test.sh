# import: array
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_array_is_gone() {
    array.declare a 1 2 3
    array.undeclare a
    array.length a n
    assert_eq 0 "$n"
}

test_can_be_declared_again() {
    array.declare a 1 2
    array.undeclare a
    array.declare a 7
    assert_eq "7|" "$(contents a)"
}

test_other_arrays_untouched() {
    array.declare a 1; array.declare b 2
    array.undeclare a
    assert_eq "2|" "$(contents b)"
}

test_undeclaring_something_that_does_not_exist_is_harmless() {
    assert_ok 'array.undeclare neverdeclared'
}

test_bad_name_is_rejected() {
    assert_rc 2 "array.undeclare 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 100 200 'array.declare a 1 2 3; array.undeclare a' 'declare 3 + undeclare'
}
