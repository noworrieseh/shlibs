# import: array
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_creates_an_empty_array() {
    array.declare a
    array.length a n
    assert_eq 0 "$n"
}

test_creates_an_array_with_elements() {
    array.declare a x 'b c' ''
    assert_eq "x|b c||" "$(contents a)"
}

test_declaring_again_empties_it() {
    array.declare a 1 2 3
    array.declare a
    assert_eq "" "$(contents a)"
    array.declare a 9
    assert_eq "9|" "$(contents a)"
}

test_elements_may_hold_any_text() {
    array.declare a '*' '$HOME' "it's" 'say "hi"' 'back\slash' "x
y"
    array.length a n
    assert_eq 6 "$n"
    array.get a 5 v
    assert_eq "x
y" "$v"
    array.get a 1 v
    assert_eq '$HOME' "$v"
}

test_arrays_are_independent() {
    array.declare a 1 2
    array.declare b 3
    array.push a 9
    assert_eq "1|2|9|" "$(contents a)"
    assert_eq "3|" "$(contents b)"
}

test_array_names_sharing_a_prefix_do_not_collide() {
    array.declare A one
    array.declare A_B two
    assert_eq "one|" "$(contents A)"
    assert_eq "two|" "$(contents A_B)"
}

test_bad_name_is_rejected() {
    assert_rc 2 "array.declare 'bad name' x"
    assert_rc 2 "array.declare ''"
    assert_rc 2 "array.declare 1abc"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=250 ;;   # portable default: about 55 us on macOS
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 200 'array.declare a x y z'
}
