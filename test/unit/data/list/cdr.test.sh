# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.list
# import: shlibs.compat
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_all_but_the_first_element() {
    data.array.local L D
    data.list.list L a b c
    data.list.cdr L D
    assert_eq "b|c|" "$(contents D)"
}

test_an_empty_list_gives_an_empty_list() {
    data.array.local L D
    data.list.list L
    data.list.cdr L D
    data.array.length D n
    assert_eq 0 "$n"
}

test_an_absent_list_is_status_2() {
    assert_rc 2 'data.list.cdr NOPE D'
}

test_replaces_the_destination() {
    data.array.local L D
    data.list.list L a b c
    data.list.list D x y z
    data.list.cdr L D
    assert_eq "b|c|" "$(contents D)"
}

test_destination_may_be_the_source() {
    data.array.global L
    data.list.list L a b c
    data.list.cdr L L
    assert_eq "b|c|" "$(contents L)"
}

test_any_text_is_kept() {
    data.array.local L
    data.array.global D
    data.list.list L a 'b c' '' "x
y"
    data.list.cdr L D
    assert_eq "b c||x
y|" "$(contents D)"
}

test_bad_arguments() {
    data.array.global L
    data.list.list L a
    assert_rc 2 'data.list.cdr L'
    assert_rc 2 "data.list.cdr 'bad name' D"
    assert_rc 2 "data.list.cdr L 'bad name'"
}

test_works_under_shlibs_compat() {
    data.array.local L D
    f() { data.list.list L x y z; data.list.cdr L D; data.array.join D , o; echo "$o"; }
    assert_out "y,z" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global D
    case $TEST_SHELL in
        sh) _budget=1000 ;;   # data.array.slice copies element by element in the default
        *)  _budget=500 ;;
    esac
    assert_perf "$_budget" 500 'data.list.cdr L D'
}
