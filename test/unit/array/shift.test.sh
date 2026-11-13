# import: array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_removes_and_returns_the_first_element() {
    array.declare a x y z
    array.shift a v
    assert_eq x "$v"
    assert_eq "y|z|" "$(contents a)"
}

test_prints_without_an_output_variable() {
    array.declare a x y
    assert_out x 'array.shift a'
}

test_empty_array_fails_and_clears_the_variable() {
    array.declare a
    v=STALE
    array.shift a v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_shift_everything() {
    array.declare a 1 2 3
    array.shift a x; array.shift a y; array.shift a z
    assert_eq "1 2 3" "$x $y $z"
    array.length a n
    assert_eq 0 "$n"
}

test_elements_with_spaces_newlines_and_empty_strings() {
    array.declare a "x
y" '' 'a b'
    array.shift a v
    assert_eq "x
y" "$v"
    array.shift a v
    assert_eq "" "$v"
    assert_eq "a b|" "$(contents a)"
}

test_push_and_shift_make_a_queue() {
    array.declare a
    array.push a 1; array.push a 2
    array.shift a v; assert_eq 1 "$v"
    array.push a 3
    array.shift a v; assert_eq 2 "$v"
    array.shift a v; assert_eq 3 "$v"
}

test_bad_names_are_rejected() {
    assert_rc 2 "array.shift 'bad name'"
    array.declare a x
    assert_rc 2 "array.shift a 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { array.declare a p q r; array.shift a v; array.length a n; echo "$v $n"; }
    assert_out "p 2" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

# Measured on a 1000-element array, so a cost that grows with the length shows.
test_perf() {
    array.declare a; i=0; while [ $i -lt 1000 ]; do array.push a $i; i=$((i + 1)); done
    case $TEST_SHELL in
        sh) _budget=25000 _n=20 ;;   # portable default moves every element: about 5.4 ms on macOS
        *) _budget=5000 _n=100 ;;
    esac
    assert_perf "$_budget" "$_n" 'array.shift a v' 'shift from 1000'
}
