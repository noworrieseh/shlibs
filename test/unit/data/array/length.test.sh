# import: data.array
# import: shlibs.compat

test_counts_elements() {
    data.array.declare a x y z
    assert_out 3 'data.array.length a'
}

test_empty_array() {
    data.array.declare a
    assert_out 0 'data.array.length a'
}

test_elements_with_spaces_and_empty_strings_count_once() {
    data.array.declare a 'a b' '' "x
y"
    data.array.length a n
    assert_eq 3 "$n"
}

test_into_variable() {
    data.array.declare a 1 2
    data.array.length a n
    assert_eq 2 "$n"
}

test_undeclared_array_is_empty() {
    data.array.length nosuchvar n
    assert_eq 0 "$n"
}

test_bad_names_are_rejected() {
    assert_rc 2 "data.array.length 'bad name'"
    assert_rc 2 "data.array.length ''"
    data.array.declare a x
    assert_rc 2 "data.array.length a 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p q r s; data.array.length a n; echo "$n"; }
    assert_out 4 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a x y z
    assert_perf 100 500 'data.array.length a v'
}
