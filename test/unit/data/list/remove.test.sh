# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.list
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_removes_every_match() {
    data.array.local L D
    data.list.list L a b a c a
    data.list.remove a L D
    assert_eq "b|c|" "$(contents D)"
}

test_keeps_the_order_of_the_others() {
    data.array.local L D
    data.list.list L c a b a d
    data.list.remove a L D
    assert_eq "c|b|d|" "$(contents D)"
}

test_no_match_copies_the_list() {
    data.array.local L D
    data.list.list L a b
    data.list.remove z L D
    assert_eq "a|b|" "$(contents D)"
}

test_removes_in_place() {
    data.array.global L
    data.list.list L a b a c
    data.list.remove a L L
    assert_eq "b|c|" "$(contents L)"
}

test_removes_every_element() {
    data.array.global L
    data.list.list L a a a
    data.list.remove a L L
    data.array.length L n
    assert_eq 0 "$n"
}

test_replaces_the_destination() {
    data.array.local L D
    data.list.list L a b
    data.list.list D x y z
    data.list.remove a L D
    assert_eq "b|" "$(contents D)"
}

test_empty_values_are_ordinary_elements() {
    data.array.local D
    data.array.global L
    data.list.list L '' a '' b
    data.list.remove '' L D
    assert_eq "a|b|" "$(contents D)"
}

test_bad_arguments() {
    data.array.global L
    data.list.list L a
    assert_rc 2 'data.list.remove a L'
    assert_rc 2 "data.list.remove a 'bad name' D"
    assert_rc 2 "data.list.remove a L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global D
    assert_perf 2500 200 'data.list.remove a L D'
}
