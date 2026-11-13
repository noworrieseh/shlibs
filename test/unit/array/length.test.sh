# import: array
# import: shlibs.compat

test_counts_elements() {
    array.declare a x y z
    assert_out 3 'array.length a'
}

test_empty_array() {
    array.declare a
    assert_out 0 'array.length a'
}

test_elements_with_spaces_and_empty_strings_count_once() {
    array.declare a 'a b' '' "x
y"
    array.length a n
    assert_eq 3 "$n"
}

test_into_variable() {
    array.declare a 1 2
    array.length a n
    assert_eq 2 "$n"
}

test_undeclared_array_is_empty() {
    array.length nosuchvar n
    assert_eq 0 "$n"
}

test_bad_names_are_rejected() {
    assert_rc 2 "array.length 'bad name'"
    assert_rc 2 "array.length ''"
    array.declare a x
    assert_rc 2 "array.length a 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { array.declare a p q r s; array.length a n; echo "$n"; }
    assert_out 4 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    array.declare a x y z
    assert_perf 100 500 'array.length a v'
}
