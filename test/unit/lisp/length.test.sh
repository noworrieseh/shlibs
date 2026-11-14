# import: lisp
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_counts_the_elements() {
    lisp.list L a b c
    lisp.length L n
    assert_eq 3 "$n"
}

test_an_empty_list_has_length_zero() {
    lisp.list L
    lisp.length L n
    assert_eq 0 "$n"
}

test_an_absent_list_has_length_zero() {
    lisp.length NOPE n
    assert_eq 0 "$n"
}

test_prints_without_an_output_variable() {
    lisp.list L a b
    assert_out 2 'lisp.length L'
}

test_every_element_counts_including_empty_ones() {
    lisp.list L '' '' ''
    lisp.length L n
    assert_eq 3 "$n"
}

test_bad_arguments() {
    lisp.list L a
    assert_rc 2 "lisp.length 'bad name'"
    assert_rc 2 "lisp.length L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'lisp.length L n'
}
