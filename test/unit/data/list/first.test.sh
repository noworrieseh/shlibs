# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.list
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_returns_the_first_element() {
    data.array.global L
    data.list.list L a b c
    data.list.first L v
    assert_eq a "$v"
}

test_is_the_same_function_as_car() {
    data.array.global L
    data.list.list L a b
    data.list.first L v
    data.list.car L w
    assert_eq "$w" "$v"
}

test_empty_list_fails() {
    data.array.global L
    data.list.list L
    assert_rc 1 'data.list.first L'
}

test_bad_arguments() {
    data.array.global L
    data.list.list L a
    assert_rc 2 "data.list.first 'bad name'"
    assert_rc 2 "data.list.first L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'data.list.first L v'
}
