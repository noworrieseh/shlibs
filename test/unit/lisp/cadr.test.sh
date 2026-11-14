# import: lisp
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_second_element() {
    lisp.list L a b c
    lisp.cadr L v
    assert_eq b "$v"
}

test_prints_without_an_output_variable() {
    lisp.list L a b
    assert_out b 'lisp.cadr L'
}

test_short_list_fails_and_clears_the_variable() {
    lisp.list L a
    v=STALE
    lisp.cadr L v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_bad_arguments() {
    lisp.list L a b
    assert_rc 2 "lisp.cadr 'bad name'"
    assert_rc 2 "lisp.cadr L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'lisp.cadr L v'
}
