# import: lisp
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_index_of_the_first_match() {
    lisp.list L a b c b
    lisp.position b L i
    assert_eq 1 "$i"
}

test_zero_for_the_first_element() {
    lisp.list L a b
    lisp.position a L i
    assert_eq 0 "$i"
}

test_prints_without_an_output_variable() {
    lisp.list L a b c
    assert_out 2 'lisp.position c L'
}

test_absent_value_fails_and_clears_the_variable() {
    lisp.list L a b
    i=STALE
    lisp.position z L i
    assert_eq 1 "$?"
    assert_eq "" "$i"
}

test_an_empty_string_can_be_found() {
    lisp.list L a '' b
    lisp.position '' L i
    assert_eq 1 "$i"
}

test_bad_arguments() {
    lisp.list L a
    assert_rc 2 'lisp.position a L extra more'
    assert_rc 2 "lisp.position a 'bad name'"
    assert_rc 2 "lisp.position a L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 200 'lisp.position b L i'
}
