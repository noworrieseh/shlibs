# import: lisp
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_returns_the_first_element() {
    lisp.list L a b c
    lisp.first L v
    assert_eq a "$v"
}

test_is_the_same_function_as_car() {
    lisp.list L a b
    lisp.first L v
    lisp.car L w
    assert_eq "$w" "$v"
}

test_empty_list_fails() {
    lisp.list L
    assert_rc 1 'lisp.first L'
}

test_bad_arguments() {
    lisp.list L a
    assert_rc 2 "lisp.first 'bad name'"
    assert_rc 2 "lisp.first L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'lisp.first L v'
}
