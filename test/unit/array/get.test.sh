# import: array
# import: shlibs.compat

test_by_index() {
    array.declare a x y z
    array.get a 0 v; assert_eq x "$v" "0"
    array.get a 1 v; assert_eq y "$v" "1"
    array.get a 2 v; assert_eq z "$v" "2"
}

test_negative_index_counts_from_the_end() {
    array.declare a x y z
    array.get a -1 v; assert_eq z "$v" "-1"
    array.get a -3 v; assert_eq x "$v" "-3"
}

test_prints_without_an_output_variable() {
    array.declare a x y
    assert_out y 'array.get a 1'
}

test_out_of_range_fails_and_clears_the_variable() {
    array.declare a x y
    v=STALE
    array.get a 2 v
    assert_eq 1 "$?"
    assert_eq "" "$v"
    v=STALE
    array.get a -3 v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_empty_array() {
    array.declare a
    assert_rc 1 'array.get a 0'
}

test_elements_with_spaces_newlines_and_empty_strings() {
    array.declare a 'a  b' '' "x
y"
    array.get a 0 v; assert_eq 'a  b' "$v"
    array.get a 1 v; assert_eq '' "$v"
    array.get a 2 v; assert_eq "x
y" "$v"
}

test_bad_arguments_are_rejected() {
    array.declare a x
    assert_rc 2 "array.get 'bad name' 0"
    assert_rc 2 "array.get a abc"
    assert_rc 2 "array.get a ''"
    assert_rc 2 "array.get a 1.5"
    assert_rc 2 "array.get a 0 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { array.declare a p q r; array.get a 0 x; array.get a -1 y; echo "$x$y"; }
    assert_out "pr" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    array.declare a x y z
    assert_perf 250 500 'array.get a 1 v'
}
