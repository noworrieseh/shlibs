# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.list
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_zero_copies_the_list() {
    data.array.local L D
    data.list.list L a b c
    data.list.nthcdr L 0 D
    assert_eq "a|b|c|" "$(contents D)"
}

test_tail_from_an_index() {
    data.array.local L D
    data.list.list L a b c d
    data.list.nthcdr L 2 D
    assert_eq "c|d|" "$(contents D)"
}

test_past_the_end_gives_an_empty_list() {
    data.array.local L D
    data.list.list L a b
    data.list.nthcdr L 5 D
    data.array.length D n
    assert_eq 0 "$n"
}

test_negative_index_counts_from_the_end() {
    data.array.local L D
    data.list.list L a b c d
    data.list.nthcdr L -2 D
    assert_eq "c|d|" "$(contents D)"
}

test_destination_may_be_the_source() {
    data.array.global L
    data.list.list L a b c
    data.list.nthcdr L 1 L
    assert_eq "b|c|" "$(contents L)"
}

test_bad_arguments() {
    data.array.global L
    data.list.list L a
    assert_rc 2 'data.list.nthcdr L 0'
    assert_rc 2 "data.list.nthcdr 'bad name' 0 D"
    assert_rc 2 'data.list.nthcdr L x D'
    assert_rc 2 "data.list.nthcdr L 0 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global D
    case $TEST_SHELL in
        dash) _budget=1000 ;;   # data.array.slice copies element by element in the default
        *)  _budget=500 ;;
    esac
    assert_perf "$_budget" 500 'data.list.nthcdr L 1 D'
}
