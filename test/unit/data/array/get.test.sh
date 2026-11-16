# import: data.array
# import: shlibs.compat

test_by_index() {
    data.array.declare a x y z
    data.array.get a 0 v; assert_eq x "$v" "0"
    data.array.get a 1 v; assert_eq y "$v" "1"
    data.array.get a 2 v; assert_eq z "$v" "2"
}

test_negative_index_counts_from_the_end() {
    data.array.declare a x y z
    data.array.get a -1 v; assert_eq z "$v" "-1"
    data.array.get a -3 v; assert_eq x "$v" "-3"
}

test_prints_without_an_output_variable() {
    data.array.declare a x y
    assert_out y 'data.array.get a 1'
}

test_out_of_range_fails_and_clears_the_variable() {
    data.array.declare a x y
    v=STALE
    data.array.get a 2 v
    assert_eq 1 "$?"
    assert_eq "" "$v"
    v=STALE
    data.array.get a -3 v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_empty_array() {
    data.array.declare a
    assert_rc 1 'data.array.get a 0'
}

test_elements_with_spaces_newlines_and_empty_strings() {
    data.array.declare a 'a  b' '' "x
y"
    data.array.get a 0 v; assert_eq 'a  b' "$v"
    data.array.get a 1 v; assert_eq '' "$v"
    data.array.get a 2 v; assert_eq "x
y" "$v"
}

test_bad_arguments_are_rejected() {
    data.array.declare a x
    assert_rc 2 "data.array.get 'bad name' 0"
    assert_rc 2 "data.array.get a abc"
    assert_rc 2 "data.array.get a ''"
    assert_rc 2 "data.array.get a 1.5"
    assert_rc 2 "data.array.get a 0 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p q r; data.array.get a 0 x; data.array.get a -1 y; echo "$x$y"; }
    assert_out "pr" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a x y z
    assert_perf 250 500 'data.array.get a 1 v'
}
