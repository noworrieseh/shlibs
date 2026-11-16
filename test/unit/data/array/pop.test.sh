# import: data.array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_removes_and_returns_the_last_element() {
    data.array.declare a x y z
    data.array.pop a v
    assert_eq z "$v"
    assert_eq "x|y|" "$(contents a)"
}

test_prints_without_an_output_variable() {
    data.array.declare a x y
    assert_out y 'data.array.pop a'
}

test_empty_array_fails_and_clears_the_variable() {
    data.array.declare a
    v=STALE
    data.array.pop a v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_pop_everything() {
    data.array.declare a 1 2 3
    data.array.pop a x; data.array.pop a y; data.array.pop a z
    assert_eq "3 2 1" "$x $y $z"
    data.array.length a n
    assert_eq 0 "$n"
}

test_elements_with_spaces_newlines_and_empty_strings() {
    data.array.declare a 'a b' '' "x
y"
    data.array.pop a v
    assert_eq "x
y" "$v"
    data.array.pop a v
    assert_eq "" "$v"
    assert_eq "a b|" "$(contents a)"
}

test_push_then_pop_is_a_stack() {
    data.array.declare a
    data.array.push a 1; data.array.push a 2
    data.array.pop a v; assert_eq 2 "$v"
    data.array.push a 3
    data.array.pop a v; assert_eq 3 "$v"
    data.array.pop a v; assert_eq 1 "$v"
}

test_bad_names_are_rejected() {
    assert_rc 2 "data.array.pop 'bad name'"
    data.array.declare a x
    assert_rc 2 "data.array.pop a 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p q r; data.array.pop a v; data.array.length a n; echo "$v $n"; }
    assert_out "r 2" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

# Measured on a 1000-element array, so a cost that grows with the length shows.
test_perf() {
    data.array.declare a; i=0; while [ $i -lt 1000 ]; do data.array.push a $i; i=$((i + 1)); done
    assert_perf 5000 100 'data.array.pop a v' 'pop from 1000'
}
