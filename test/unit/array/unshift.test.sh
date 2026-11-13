# import: array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_inserts_at_the_front() {
    array.declare a y z
    array.unshift a x
    assert_eq "x|y|z|" "$(contents a)"
}

test_several_keep_the_order_given() {
    array.declare a 3
    array.unshift a 1 2
    assert_eq "1|2|3|" "$(contents a)"
}

test_onto_an_empty_array() {
    array.declare a
    array.unshift a only
    assert_eq "only|" "$(contents a)"
}

test_elements_with_spaces_newlines_and_empty_strings() {
    array.declare a z
    array.unshift a 'a b' '' "x
y"
    assert_eq "a b||x
y|z|" "$(contents a)"
}

test_nothing_to_insert() {
    array.declare a x
    assert_ok 'array.unshift a'
    assert_eq "x|" "$(contents a)"
}

test_bad_name_is_rejected() {
    assert_rc 2 "array.unshift 'bad name' x"
}

test_works_under_shlibs_compat() {
    f() { array.declare a q r; array.unshift a p; contents a; }
    assert_out "p|q|r|" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    array.declare a
    case $TEST_SHELL in
        sh) _budget=5000 ;;   # portable default moves every element: about 720 us on macOS
        *) _budget=500 ;;
    esac
    assert_perf "$_budget" 200 'array.unshift a x' 'unshift up to 200'
}
