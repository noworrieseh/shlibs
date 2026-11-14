# import: lisp
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_empty_list_is_null() {
    lisp.list L
    assert_rc 0 'lisp.null L'
}

test_absent_list_is_null() {
    assert_rc 0 'lisp.null NOPE'
}

test_non_empty_list_is_not_null() {
    lisp.list L a
    assert_rc 1 'lisp.null L'
}

test_an_empty_string_element_is_not_null() {
    lisp.list L ''
    assert_rc 1 'lisp.null L'
}

test_bad_arguments() {
    assert_rc 2 "lisp.null 'bad name'"
    assert_rc 2 'lisp.null'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'lisp.null L'
}
