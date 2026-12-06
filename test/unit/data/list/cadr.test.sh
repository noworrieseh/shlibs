# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.list
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_second_element() {
    data.array.global L
    data.list.list L a b c
    data.list.cadr L v
    assert_eq b "$v"
}

test_prints_without_an_output_variable() {
    data.array.global L
    data.list.list L a b
    assert_out b 'data.list.cadr L'
}

test_short_list_fails_and_clears_the_variable() {
    data.array.global L
    data.list.list L a
    v=STALE
    data.list.cadr L v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_bad_arguments() {
    data.array.global L
    data.list.list L a b
    assert_rc 2 "data.list.cadr 'bad name'"
    assert_rc 2 "data.list.cadr L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'data.list.cadr L v'
}
