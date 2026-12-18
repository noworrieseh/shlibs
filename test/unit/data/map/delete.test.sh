# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map
# import: data.array

setup() { data.map.declare T; data.map.set T a 1; data.map.set T b 2; data.map.set T c 3; }

test_removes_only_that_key() {
    data.map.delete T b
    assert_rc 1 'data.map.has T b'
    assert_ok 'data.map.has T a'
    assert_ok 'data.map.has T c'
    data.map.get T c r
    assert_eq 3 "$r"
}

test_missing_key_is_harmless() {
    run 'data.map.delete T nosuch'
    assert_ok 'data.map.has T a'
}

test_can_set_again_after_delete() {
    data.map.delete T a
    data.map.set T a 9
    data.map.get T a r
    assert_eq 9 "$r"
}

test_delete_everything() {
    data.map.delete T a; data.map.delete T b; data.map.delete T c
    data.array.local K
    local n
    data.map.keys T K
    data.array.length K n
    assert_eq 0 "$n"
    data.map.set T z 1
    data.map.get T z r
    assert_eq 1 "$r"
}

test_key_with_space() {
    data.map.set T 'x y' 1
    data.map.delete T 'x y'
    assert_rc 1 "data.map.has T 'x y'"
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/data/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=1000 ;;    # the emulation: 205-220 us
        *) _budget=250 ;;
    esac
    assert_perf "$_budget" 200 'data.map.set T k v; data.map.delete T k' 'set + delete'
}
