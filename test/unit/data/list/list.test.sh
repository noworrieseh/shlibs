# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.list
# import: shlibs.compat
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_creates_a_list() {
    data.array.global L
    data.list.list L a b c
    assert_eq "a|b|c|" "$(contents L)"
}

test_an_empty_list() {
    data.array.global L
    data.list.list L
    data.array.length L n
    assert_eq 0 "$n"
}

test_replaces_an_existing_list() {
    data.array.global L
    data.list.list L x y z
    data.list.list L a b
    assert_eq "a|b|" "$(contents L)"
}

test_any_text_is_kept() {
    data.array.local L
    data.list.list L 'a b' '' "x
y" '*' '$(x)'
    assert_eq "a b||x
y|*|\$(x)|" "$(contents L)"
}

test_bad_name() {
    assert_rc 2 "data.list.list 'bad name' a"
    assert_rc 2 "data.list.list '' a"
}

test_works_under_shlibs_compat() {
    data.array.global L
    f() { data.list.list L a b c; data.array.join L - o; echo "$o"; }
    assert_out "a-b-c" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global L
    case $TEST_SHELL in
        sh) _budget=1000 ;;   # data.array.clear plus data.array.append in the default
        *)  _budget=250 ;;
    esac
    assert_perf "$_budget" 500 'data.list.list L a b c'
}
