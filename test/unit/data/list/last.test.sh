# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.list
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_last_element() {
    data.array.global L
    data.list.list L a b c
    data.list.last L v
    assert_eq c "$v"
}

test_a_one_element_list() {
    data.array.global L
    data.list.list L only
    data.list.last L v
    assert_eq only "$v"
}

test_empty_list_fails_and_clears_the_variable() {
    data.array.global L
    data.list.list L
    v=STALE
    data.list.last L v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_prints_without_an_output_variable() {
    data.array.global L
    data.list.list L a b
    assert_out b 'data.list.last L'
}

test_bad_arguments() {
    data.array.global L
    data.list.list L a
    assert_rc 2 "data.list.last 'bad name'"
    assert_rc 2 "data.list.last L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'data.list.last L v'
}
