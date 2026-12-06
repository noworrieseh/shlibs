# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_gets_like_get() {
    data.array.declare a x 'y z' "n
l" '' '$(echo hi)'
    data.array.get_fast a 0 v; assert_eq x "$v"
    data.array.get_fast a 1 v; assert_eq 'y z' "$v"
    data.array.get_fast a 2 v; assert_eq "n
l" "$v"
    data.array.get_fast a 3 v; assert_empty "$v"
    data.array.get_fast a 4 v; assert_eq '$(echo hi)' "$v"
    assert_out x 'data.array.get_fast a 0'
}

test_past_the_end_is_empty() {
    data.array.declare a x
    v=stale
    data.array.get_fast a 5 v
    assert_empty "$v"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p q r; data.array.get_fast a 0 v; data.array.get_fast a 2 w; echo "$v $w"; }
    assert_out "p r" 'shlibs.compat f'
}

test_perf() {
    data.array.declare a x y z
    case $TEST_SHELL in
        sh) assert_perf 250 500 'data.array.get_fast a 1 v' ;;     # the checked data.array.get: 38 us
        *) assert_perf 50 500 'data.array.get_fast a 1 v' ;;       # 3-7 us (bash 5, bash 3.2, zsh)
    esac
}
