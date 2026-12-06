# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.list
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_returns_the_tail_from_the_first_match() {
    data.array.local L D
    data.list.list L a b c b
    data.list.member b L D
    assert_eq "b|c|b|" "$(contents D)"
}

test_finds_the_first_element() {
    data.array.local L D
    data.list.list L a b
    data.list.member a L D
    assert_eq "a|b|" "$(contents D)"
}

test_absent_value_fails_and_clears_the_destination() {
    data.array.local L D
    data.list.list L a b
    data.list.list D x y
    data.list.member z L D
    assert_eq 1 "$?"
    data.array.length D n
    assert_eq 0 "$n"
}

test_an_absent_list_is_status_2() {
    assert_rc 2 'data.list.member z NOPE D'
}

test_values_are_text_not_patterns() {
    data.array.local L D E
    data.list.list L 'a*' abc
    data.list.member 'a*' L D
    assert_eq "a*|abc|" "$(contents D)"
    data.list.member '*' L E
    assert_eq 1 "$?"
}

# the walk is a data.array cursor: it must not outlive the call, found or not
test_leaves_no_cursor_behind() {
    data.array.local L D
    data.list.list L a b c
    data.list.member b L D
    assert_no_vars __data_list_member_c
    data.list.member z L D
    assert_no_vars __data_list_member_c
}

test_the_destination_may_be_the_list() {
    data.array.local L
    data.list.list L a b c b
    data.list.member b L L
    assert_eq "b|c|b|" "$(contents L)"
}

test_the_last_element_can_be_found() {
    data.array.local L D
    data.list.list L a b c
    data.list.member c L D
    assert_eq "c|" "$(contents D)"
}

test_bad_arguments() {
    data.array.global L
    data.list.list L a
    assert_rc 2 'data.list.member a L'
    assert_rc 2 "data.list.member a 'bad name' D"
    assert_rc 2 "data.list.member a L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global D
    assert_perf 2500 200 'data.list.member b L D'
}
