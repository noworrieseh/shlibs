# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_sets_and_appends() {
    data.array.declare a x y
    data.array.set_fast a 0 'X 0'
    data.array.set_fast a 2 'n
l'
    data.array.set_fast a 3 '$(touch z)'
    assert_eq 'X 0|y|n
l|$(touch z)|' "$(contents a)"
    assert_no_file z
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p q; data.array.set_fast a 1 Q; data.array.set_fast a 2 R; data.array.join a , v; echo "$v"; }
    assert_out "p,Q,R" 'shlibs.compat f'
}

test_perf() {
    data.array.declare a x y z
    case $TEST_SHELL in
        sh) assert_perf 250 500 'data.array.set_fast a 1 v' ;;     # the checked data.array.set: 25 us
        *) assert_perf 50 500 'data.array.set_fast a 1 v' ;;       # 0-5 us (bash 5, bash 3.2, zsh)
    esac
}
