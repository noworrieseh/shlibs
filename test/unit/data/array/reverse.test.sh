# import: data.array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_reverses_in_place() {
    data.array.declare a 1 2 3 4
    data.array.reverse a
    assert_eq "4|3|2|1|" "$(contents a)"
}

test_odd_length() {
    data.array.declare a 1 2 3
    data.array.reverse a
    assert_eq "3|2|1|" "$(contents a)"
}

test_empty_and_single_element() {
    data.array.declare a
    data.array.reverse a
    assert_eq "" "$(contents a)"
    data.array.declare b only
    data.array.reverse b
    assert_eq "only|" "$(contents b)"
}

test_elements_with_spaces_newlines_and_empty_strings() {
    data.array.declare a 'a b' '' "x
y" '*'
    data.array.reverse a
    assert_eq "*|x
y||a b|" "$(contents a)"
}

test_reversing_twice_restores_the_order() {
    data.array.declare a c a b
    data.array.reverse a; data.array.reverse a
    assert_eq "c|a|b|" "$(contents a)"
}

test_other_arrays_are_untouched() {
    data.array.declare a 1 2 3; data.array.declare other 7 8 9
    data.array.reverse a
    assert_eq "7|8|9|" "$(contents other)"
}

test_bad_name_is_rejected() {
    assert_rc 2 "data.array.reverse 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a x y z; data.array.reverse a; contents a; }
    assert_out "z|y|x|" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    i=0; while [ "$i" -lt 50 ]; do data.array.push a "e$((i * 7 % 37))"; i=$((i + 1)); done
    assert_perf 2500 50 'data.array.reverse a' 'reverse 50'
}
