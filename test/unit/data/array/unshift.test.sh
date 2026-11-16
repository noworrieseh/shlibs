# import: data.array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_inserts_at_the_front() {
    data.array.declare a y z
    data.array.unshift a x
    assert_eq "x|y|z|" "$(contents a)"
}

test_several_keep_the_order_given() {
    data.array.declare a 3
    data.array.unshift a 1 2
    assert_eq "1|2|3|" "$(contents a)"
}

test_onto_an_empty_array() {
    data.array.declare a
    data.array.unshift a only
    assert_eq "only|" "$(contents a)"
}

test_elements_with_spaces_newlines_and_empty_strings() {
    data.array.declare a z
    data.array.unshift a 'a b' '' "x
y"
    assert_eq "a b||x
y|z|" "$(contents a)"
}

test_nothing_to_insert() {
    data.array.declare a x
    assert_ok 'data.array.unshift a'
    assert_eq "x|" "$(contents a)"
}

test_bad_name_is_rejected() {
    assert_rc 2 "data.array.unshift 'bad name' x"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a q r; data.array.unshift a p; contents a; }
    assert_out "p|q|r|" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a
    case $TEST_SHELL in
        sh) _budget=5000 ;;   # portable default moves every element: about 720 us on macOS
        *) _budget=500 ;;
    esac
    assert_perf "$_budget" 200 'data.array.unshift a x' 'unshift up to 200'
}
