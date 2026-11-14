# import: lisp
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_removes_every_match() {
    lisp.list L a b a c a
    lisp.remove a L D
    assert_eq "b|c|" "$(contents D)"
}

test_keeps_the_order_of_the_others() {
    lisp.list L c a b a d
    lisp.remove a L D
    assert_eq "c|b|d|" "$(contents D)"
}

test_no_match_copies_the_list() {
    lisp.list L a b
    lisp.remove z L D
    assert_eq "a|b|" "$(contents D)"
}

test_removes_in_place() {
    lisp.list L a b a c
    lisp.remove a L L
    assert_eq "b|c|" "$(contents L)"
}

test_removes_every_element() {
    lisp.list L a a a
    lisp.remove a L L
    array.length L n
    assert_eq 0 "$n"
}

test_replaces_the_destination() {
    lisp.list L a b
    lisp.list D x y z
    lisp.remove a L D
    assert_eq "b|" "$(contents D)"
}

test_empty_values_are_ordinary_elements() {
    lisp.list L '' a '' b
    lisp.remove '' L D
    assert_eq "a|b|" "$(contents D)"
}

test_bad_arguments() {
    lisp.list L a
    assert_rc 2 'lisp.remove a L'
    assert_rc 2 "lisp.remove a 'bad name' D"
    assert_rc 2 "lisp.remove a L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 200 'lisp.remove a L D'
}
