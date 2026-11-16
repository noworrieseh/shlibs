# import: data.array
# import: shlibs.compat

test_joins_with_a_separator() {
    data.array.declare a x y z
    data.array.join a , j
    assert_eq "x,y,z" "$j"
}

test_prints_without_an_output_variable() {
    data.array.declare a 1 2 3
    assert_out "1-2-3" 'data.array.join a -'
}

test_single_element_and_empty_array() {
    data.array.declare a only
    data.array.join a , j; assert_eq only "$j"
    data.array.declare b
    data.array.join b , j; assert_eq "" "$j"
}

test_separator_may_be_empty_or_several_characters() {
    data.array.declare a x y z
    data.array.join a '' j;      assert_eq xyz "$j"
    data.array.join a ' :: ' j;  assert_eq "x :: y :: z" "$j"
}

test_elements_with_spaces_empty_strings_and_globs() {
    data.array.declare a 'a b' '' '*' "x
y"
    data.array.join a '|' j
    assert_eq "a b||*|x
y" "$j"
}

test_bad_names_are_rejected() {
    assert_rc 2 "data.array.join 'bad name' ,"
    data.array.declare a x
    assert_rc 2 "data.array.join a , 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p q r; data.array.join a + j; echo "$j"; }
    assert_out "p+q+r" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a x y z
    assert_perf 500 200 'data.array.join a , v'
}
