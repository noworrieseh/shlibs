# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_creates_an_empty_array() {
    data.array.declare a
    data.array.length a n
    assert_eq 0 "$n"
}

test_creates_an_array_with_elements() {
    data.array.declare a x 'b c' ''
    assert_eq "x|b c||" "$(contents a)"
}

test_existing_array_is_status_1() {
    data.array.declare a 1 2 3
    assert_rc 1 'data.array.declare a 9'
    assert_eq "1|2|3|" "$(contents a)" "the array is untouched"
}

test_existing_variable_is_status_1() {
    a=scalar
    assert_rc 1 'data.array.declare a x'
    assert_eq scalar "$a" "the variable is untouched"
}

test_undeclare_frees_the_name() {
    data.array.declare a 1 2
    data.array.undeclare a
    assert_ok 'data.array.declare a 9'
    assert_eq "9|" "$(contents a)"
}

test_clear_empties_an_existing_array() {
    data.array.declare a 1 2 3
    data.array.clear a
    assert_eq "" "$(contents a)"
}

test_elements_may_hold_any_text() {
    data.array.declare a '*' '$HOME' "it's" 'say "hi"' 'back\slash' "x
y"
    data.array.length a n
    assert_eq 6 "$n"
    data.array.get a 5 v
    assert_eq "x
y" "$v"
    data.array.get a 1 v
    assert_eq '$HOME' "$v"
}

test_arrays_are_independent() {
    data.array.declare a 1 2
    data.array.declare b 3
    data.array.append a 9
    assert_eq "1|2|9|" "$(contents a)"
    assert_eq "3|" "$(contents b)"
}

test_array_names_sharing_a_prefix_do_not_collide() {
    data.array.declare A one
    data.array.declare A_B two
    assert_eq "one|" "$(contents A)"
    assert_eq "two|" "$(contents A_B)"
}

test_bad_name_is_rejected() {
    assert_rc 2 "data.array.declare 'bad name' x"
    assert_rc 2 "data.array.declare ''"
    assert_rc 2 "data.array.declare 1abc"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=250 ;;   # portable default: about 55 us on macOS
        *) _budget=50 ;;
    esac
    # a fresh name each call: declaring a name twice fails
    _i=0
    assert_perf "$_budget" 200 'data.array.declare "a$_i" x y z; _i=$((_i + 1))' 'data.array.declare'
}
