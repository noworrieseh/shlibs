# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.list
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_zero_is_the_first_element() {
    data.array.global L
    data.list.list L a b c
    data.list.nth L 0 v
    assert_eq a "$v"
}

test_positive_index() {
    data.array.global L
    data.list.list L a b c
    data.list.nth L 2 v
    assert_eq c "$v"
}

test_negative_index_counts_from_the_end() {
    data.array.global L
    data.list.list L a b c
    data.list.nth L -1 v
    assert_eq c "$v"
    data.list.nth L -3 w
    assert_eq a "$w"
}

test_out_of_range_fails_and_clears_the_variable() {
    data.array.global L
    data.list.list L a b
    v=STALE
    data.list.nth L 2 v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_prints_without_an_output_variable() {
    data.array.global L
    data.list.list L a b
    assert_out b 'data.list.nth L 1'
}

test_bad_arguments() {
    data.array.global L
    data.list.list L a
    assert_rc 2 "data.list.nth 'bad name' 0"
    assert_rc 2 'data.list.nth L x'
    assert_rc 2 "data.list.nth L 0 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'data.list.nth L 1 v'
}
