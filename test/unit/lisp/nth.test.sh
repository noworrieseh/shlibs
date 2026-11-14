# import: lisp
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_zero_is_the_first_element() {
    lisp.list L a b c
    lisp.nth L 0 v
    assert_eq a "$v"
}

test_positive_index() {
    lisp.list L a b c
    lisp.nth L 2 v
    assert_eq c "$v"
}

test_negative_index_counts_from_the_end() {
    lisp.list L a b c
    lisp.nth L -1 v
    assert_eq c "$v"
    lisp.nth L -3 w
    assert_eq a "$w"
}

test_out_of_range_fails_and_clears_the_variable() {
    lisp.list L a b
    v=STALE
    lisp.nth L 2 v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_prints_without_an_output_variable() {
    lisp.list L a b
    assert_out b 'lisp.nth L 1'
}

test_bad_arguments() {
    lisp.list L a
    assert_rc 2 "lisp.nth 'bad name' 0"
    assert_rc 2 'lisp.nth L x'
    assert_rc 2 "lisp.nth L 0 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'lisp.nth L 1 v'
}
