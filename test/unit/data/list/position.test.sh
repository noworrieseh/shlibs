# import: data.list
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_index_of_the_first_match() {
    data.array.global L
    data.list.list L a b c b
    data.list.position b L i
    assert_eq 1 "$i"
}

test_zero_for_the_first_element() {
    data.array.global L
    data.list.list L a b
    data.list.position a L i
    assert_eq 0 "$i"
}

test_prints_without_an_output_variable() {
    data.array.global L
    data.list.list L a b c
    assert_out 2 'data.list.position c L'
}

test_absent_value_fails_and_clears_the_variable() {
    data.array.global L
    data.list.list L a b
    i=STALE
    data.list.position z L i
    assert_eq 1 "$?"
    assert_eq "" "$i"
}

test_an_empty_string_can_be_found() {
    data.array.global L
    data.list.list L a '' b
    data.list.position '' L i
    assert_eq 1 "$i"
}

test_bad_arguments() {
    data.array.global L
    data.list.list L a
    assert_rc 2 'data.list.position a L extra more'
    assert_rc 2 "data.list.position a 'bad name'"
    assert_rc 2 "data.list.position a L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 200 'data.list.position b L i'
}
