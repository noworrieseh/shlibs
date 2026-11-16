# import: data.list
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_counts_the_elements() {
    data.list.list L a b c
    data.list.length L n
    assert_eq 3 "$n"
}

test_an_empty_list_has_length_zero() {
    data.list.list L
    data.list.length L n
    assert_eq 0 "$n"
}

test_an_absent_list_has_length_zero() {
    data.list.length NOPE n
    assert_eq 0 "$n"
}

test_prints_without_an_output_variable() {
    data.list.list L a b
    assert_out 2 'data.list.length L'
}

test_every_element_counts_including_empty_ones() {
    data.list.list L '' '' ''
    data.list.length L n
    assert_eq 3 "$n"
}

test_bad_arguments() {
    data.list.list L a
    assert_rc 2 "data.list.length 'bad name'"
    assert_rc 2 "data.list.length L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'data.list.length L n'
}
