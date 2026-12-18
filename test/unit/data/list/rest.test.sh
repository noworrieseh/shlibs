# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.list
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_returns_all_but_the_first_element() {
    data.array.local L D
    data.list.list L a b c
    data.list.rest L D
    assert_eq "b|c|" "$(contents D)"
}

test_is_the_same_function_as_cdr() {
    data.array.local L D E
    data.list.list L a b c
    data.list.rest L D
    data.list.cdr L E
    assert_eq "$(contents E)" "$(contents D)"
}

test_empty_list_gives_an_empty_list() {
    data.array.local L D
    data.list.list L
    data.list.rest L D
    data.array.length D n
    assert_eq 0 "$n"
}

test_bad_arguments() {
    data.array.global L
    data.list.list L a
    assert_rc 2 'data.list.rest L'
    assert_rc 2 "data.list.rest 'bad name' D"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global D
    case $TEST_SHELL in
        dash) _budget=1000 ;;   # data.array.slice copies element by element in the default
        *)  _budget=500 ;;
    esac
    assert_perf "$_budget" 500 'data.list.rest L D'
}
