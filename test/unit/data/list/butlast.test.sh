# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.list
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_all_but_the_last_element() {
    data.array.local L D
    data.list.list L a b c
    data.list.butlast L D
    assert_eq "a|b|" "$(contents D)"
}

test_a_one_element_list_gives_an_empty_list() {
    data.array.local L D
    data.list.list L only
    data.list.butlast L D
    data.array.length D n
    assert_eq 0 "$n"
}

test_an_empty_list_gives_an_empty_list() {
    data.array.local L D
    data.list.list L
    data.list.butlast L D
    data.array.length D n
    assert_eq 0 "$n"
}

test_destination_may_be_the_source() {
    data.array.global L
    data.list.list L a b c
    data.list.butlast L L
    assert_eq "a|b|" "$(contents L)"
}

test_any_text_is_kept() {
    data.array.local L
    data.array.global D
    data.list.list L 'a b' '' "x
y" last
    data.list.butlast L D
    assert_eq "a b||x
y|" "$(contents D)"
}

test_bad_arguments() {
    data.array.global L
    data.list.list L a
    assert_rc 2 'data.list.butlast L'
    assert_rc 2 "data.list.butlast 'bad name' D"
    assert_rc 2 "data.list.butlast L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global D
    case $TEST_SHELL in
        dash) _budget=1000 ;;   # data.array.slice copies element by element in the default
        *)  _budget=500 ;;
    esac
    assert_perf "$_budget" 500 'data.list.butlast L D'
}
