# import: data.array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_removes_and_returns_the_first_element() {
    data.array.declare a x y z
    data.array.shift a v
    assert_eq x "$v"
    assert_eq "y|z|" "$(contents a)"
}

test_prints_without_an_output_variable() {
    data.array.declare a x y
    assert_out x 'data.array.shift a'
}

test_empty_array_fails_and_clears_the_variable() {
    data.array.declare a
    v=STALE
    data.array.shift a v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_shift_everything() {
    data.array.declare a 1 2 3
    data.array.shift a x; data.array.shift a y; data.array.shift a z
    assert_eq "1 2 3" "$x $y $z"
    data.array.length a n
    assert_eq 0 "$n"
}

test_elements_with_spaces_newlines_and_empty_strings() {
    data.array.declare a "x
y" '' 'a b'
    data.array.shift a v
    assert_eq "x
y" "$v"
    data.array.shift a v
    assert_eq "" "$v"
    assert_eq "a b|" "$(contents a)"
}

test_push_and_shift_make_a_queue() {
    data.array.declare a
    data.array.push a 1; data.array.push a 2
    data.array.shift a v; assert_eq 1 "$v"
    data.array.push a 3
    data.array.shift a v; assert_eq 2 "$v"
    data.array.shift a v; assert_eq 3 "$v"
}

test_bad_names_are_rejected() {
    assert_rc 2 "data.array.shift 'bad name'"
    data.array.declare a x
    assert_rc 2 "data.array.shift a 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p q r; data.array.shift a v; data.array.length a n; echo "$v $n"; }
    assert_out "p 2" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

# Measured on a 1000-element array, so a cost that grows with the length shows.
test_perf() {
    data.array.declare a; i=0; while [ $i -lt 1000 ]; do data.array.push a $i; i=$((i + 1)); done
    case $TEST_SHELL in
        sh) _budget=25000 _n=20 ;;   # portable default moves every element: about 5.4 ms on macOS
        *) _budget=5000 _n=100 ;;
    esac
    assert_perf "$_budget" "$_n" 'data.array.shift a v' 'shift from 1000'
}
