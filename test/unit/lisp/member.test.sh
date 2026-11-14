# import: lisp
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_returns_the_tail_from_the_first_match() {
    lisp.list L a b c b
    lisp.member b L D
    assert_eq "b|c|b|" "$(contents D)"
}

test_finds_the_first_element() {
    lisp.list L a b
    lisp.member a L D
    assert_eq "a|b|" "$(contents D)"
}

test_absent_value_fails_and_clears_the_destination() {
    lisp.list L a b
    lisp.list D x y
    lisp.member z L D
    assert_eq 1 "$?"
    array.length D n
    assert_eq 0 "$n"
}

test_an_absent_list_has_no_member() {
    lisp.member z NOPE D
    assert_eq 1 "$?"
    array.length D n
    assert_eq 0 "$n"
}

test_values_are_text_not_patterns() {
    lisp.list L 'a*' abc
    lisp.member 'a*' L D
    assert_eq "a*|abc|" "$(contents D)"
    lisp.member '*' L E
    assert_eq 1 "$?"
}

test_bad_arguments() {
    lisp.list L a
    assert_rc 2 'lisp.member a L'
    assert_rc 2 "lisp.member a 'bad name' D"
    assert_rc 2 "lisp.member a L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 200 'lisp.member b L D'
}
