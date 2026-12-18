# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.list
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_concatenates_two_lists() {
    data.array.local A B D
    data.list.list A a b
    data.list.list B c d
    data.list.append A B D
    assert_eq "a|b|c|d|" "$(contents D)"
}

test_concatenates_three_lists() {
    data.array.local A B C D
    data.list.list A a
    data.list.list B b
    data.list.list C c
    data.list.append A B C D
    assert_eq "a|b|c|" "$(contents D)"
}

test_empty_lists_add_nothing() {
    data.array.local A E D
    data.list.list A a
    data.list.list E
    data.list.append A E D
    assert_eq "a|" "$(contents D)"
}

test_an_absent_source_is_status_2_and_leaves_the_destination() {
    data.array.local A D
    data.list.list A a
    data.list.list D keep
    assert_rc 2 'data.list.append A NOPE D'
    assert_eq "keep|" "$(contents D)" "DST not cleared"
}

test_replaces_the_destination() {
    data.array.local A B D
    data.list.list A a
    data.list.list B b
    data.list.list D x y z
    data.list.append A B D
    assert_eq "a|b|" "$(contents D)"
}

test_the_destination_may_not_be_a_source() {
    data.array.local A B
    data.list.list A a
    data.list.list B b
    assert_rc 2 'data.list.append A B B'
}

test_a_source_may_be_repeated() {
    data.array.local A D
    data.list.list A a b
    data.list.append A A D
    assert_eq "a|b|a|b|" "$(contents D)"
}

test_any_text_is_kept() {
    data.array.local A D B
    data.list.list A 'a b' ''
    data.list.list B "x
y"
    data.list.append A B D
    assert_eq "a b||x
y|" "$(contents D)"
}

test_bad_arguments() {
    data.array.global A
    data.list.list A a
    assert_rc 2 'data.list.append A'
    assert_rc 2 "data.list.append 'bad name' D"
    assert_rc 2 "data.list.append A 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global D
    case $TEST_SHELL in
        dash) _budget=5000 ;;   # one data.array.get and data.array.append per element
        *)  _budget=2500 ;;
    esac
    assert_perf "$_budget" 200 'data.list.append A B D'
}
