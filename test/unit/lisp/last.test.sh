# import: lisp
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_last_element() {
    lisp.list L a b c
    lisp.last L v
    assert_eq c "$v"
}

test_a_one_element_list() {
    lisp.list L only
    lisp.last L v
    assert_eq only "$v"
}

test_empty_list_fails_and_clears_the_variable() {
    lisp.list L
    v=STALE
    lisp.last L v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_prints_without_an_output_variable() {
    lisp.list L a b
    assert_out b 'lisp.last L'
}

test_bad_arguments() {
    lisp.list L a
    assert_rc 2 "lisp.last 'bad name'"
    assert_rc 2 "lisp.last L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'lisp.last L v'
}
