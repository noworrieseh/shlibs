# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.list
# import: shlibs.compat
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_prepends_a_value() {
    data.array.local L D
    data.list.list L b c
    data.list.cons a L D
    assert_eq "a|b|c|" "$(contents D)"
}

test_empty_list_gives_a_one_element_list() {
    data.array.local L D
    data.list.list L
    data.list.cons x L D
    assert_eq "x|" "$(contents D)"
}

test_prepends_in_place() {
    data.array.global L
    data.list.list L b c
    data.list.cons a L L
    assert_eq "a|b|c|" "$(contents L)"
}

test_replaces_the_destination() {
    data.array.local L D
    data.list.list L b
    data.list.list D x y z
    data.list.cons a L D
    assert_eq "a|b|" "$(contents D)"
}

test_any_text_is_a_value() {
    data.array.local L D E
    data.list.list L y
    data.list.cons 'a b' L D
    data.list.cons '' D E
    assert_eq "|a b|y|" "$(contents E)"
}

test_bad_arguments() {
    data.array.global L
    data.list.list L a
    assert_rc 2 'data.list.cons x L'
    assert_rc 2 "data.list.cons x 'bad name' D"
    assert_rc 2 "data.list.cons x L 'bad name'"
}

test_works_under_shlibs_compat() {
    data.array.local L D
    f() { data.list.list L b; data.list.cons a L D; data.array.join D , o; echo "$o"; }
    assert_out "a,b" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global D
    case $TEST_SHELL in
        sh) _budget=2500 ;;   # data.array.slice plus data.array.unshift in the default
        *)  _budget=1000 ;;
    esac
    assert_perf "$_budget" 500 'data.list.cons a L D'
}
