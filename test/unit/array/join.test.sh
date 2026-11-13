# import: array
# import: shlibs.compat

test_joins_with_a_separator() {
    array.declare a x y z
    array.join a , j
    assert_eq "x,y,z" "$j"
}

test_prints_without_an_output_variable() {
    array.declare a 1 2 3
    assert_out "1-2-3" 'array.join a -'
}

test_single_element_and_empty_array() {
    array.declare a only
    array.join a , j; assert_eq only "$j"
    array.declare b
    array.join b , j; assert_eq "" "$j"
}

test_separator_may_be_empty_or_several_characters() {
    array.declare a x y z
    array.join a '' j;      assert_eq xyz "$j"
    array.join a ' :: ' j;  assert_eq "x :: y :: z" "$j"
}

test_elements_with_spaces_empty_strings_and_globs() {
    array.declare a 'a b' '' '*' "x
y"
    array.join a '|' j
    assert_eq "a b||*|x
y" "$j"
}

test_bad_names_are_rejected() {
    assert_rc 2 "array.join 'bad name' ,"
    array.declare a x
    assert_rc 2 "array.join a , 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { array.declare a p q r; array.join a + j; echo "$j"; }
    assert_out "p+q+r" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    array.declare a x y z
    assert_perf 500 200 'array.join a , v'
}
