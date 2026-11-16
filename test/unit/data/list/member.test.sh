# import: data.list
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_returns_the_tail_from_the_first_match() {
    data.list.list L a b c b
    data.list.member b L D
    assert_eq "b|c|b|" "$(contents D)"
}

test_finds_the_first_element() {
    data.list.list L a b
    data.list.member a L D
    assert_eq "a|b|" "$(contents D)"
}

test_absent_value_fails_and_clears_the_destination() {
    data.list.list L a b
    data.list.list D x y
    data.list.member z L D
    assert_eq 1 "$?"
    data.array.length D n
    assert_eq 0 "$n"
}

test_an_absent_list_has_no_member() {
    data.list.member z NOPE D
    assert_eq 1 "$?"
    data.array.length D n
    assert_eq 0 "$n"
}

test_values_are_text_not_patterns() {
    data.list.list L 'a*' abc
    data.list.member 'a*' L D
    assert_eq "a*|abc|" "$(contents D)"
    data.list.member '*' L E
    assert_eq 1 "$?"
}

test_bad_arguments() {
    data.list.list L a
    assert_rc 2 'data.list.member a L'
    assert_rc 2 "data.list.member a 'bad name' D"
    assert_rc 2 "data.list.member a L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 200 'data.list.member b L D'
}
