# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map

setup() { data.map.global T; data.map.set T color blue; data.map.set T 'a b$(x)]*@' 'v 1'; }
teardown() { data.map.undeclare T; }

test_gets_like_get() {
    data.map.get_fast T color v
    assert_eq blue "$v"
    data.map.get_fast T 'a b$(x)]*@' v
    assert_eq 'v 1' "$v"
    assert_out blue 'data.map.get_fast T color'
}

test_a_missing_key_is_empty() {
    v=stale
    data.map.get_fast T nope v
    assert_empty "$v"
}

test_into_a_caller_local() {
    f() { local r; data.map.get_fast T color r; echo "$r"; }
    assert_out blue f
    assert_empty "${r-}"
}

test_perf() {
    case $TEST_SHELL in
        bash3|dash) assert_perf 250 500 'data.map.get_fast T color v' ;;     # the checked data.map.get: 53 us
        *) assert_perf 50 500 'data.map.get_fast T color v' ;;             # 6-7 us (bash 5, zsh)
    esac
}
