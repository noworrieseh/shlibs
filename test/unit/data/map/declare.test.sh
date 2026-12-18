# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map
# import: data.array

test_declared_array_starts_empty() {
    data.map.declare T
    data.array.local K
    local n
    data.map.keys T K
    data.array.length K n
    assert_eq 0 "$n" "key count"
}


test_two_arrays_are_independent() {
    data.map.declare A1
    data.map.declare A2
    data.map.set A1 k one
    data.map.set A2 k two
    data.map.get A1 k v1
    data.map.get A2 k v2
    assert_eq one "$v1"
    assert_eq two "$v2"
}

test_array_names_sharing_a_prefix_do_not_collide() {
    data.map.declare A
    data.map.declare A_B
    data.map.set A B_x one
    data.map.set A_B x two
    data.map.get A B_x v1
    data.map.get A_B x v2
    assert_eq one "$v1" "array A"
    assert_eq two "$v2" "array A_B"
}

test_existing_map_is_status_1() {
    data.map.declare T
    data.map.set T k v
    assert_rc 1 'data.map.declare T'
    data.map.get T k r
    assert_eq v "$r" "the map is untouched"
}

test_existing_variable_is_status_1() {
    T=scalar
    assert_rc 1 'data.map.declare T'
    assert_eq scalar "$T" "the variable is untouched"
}

test_undeclare_frees_the_name() {
    data.map.declare T
    data.map.undeclare T
    assert_ok 'data.map.declare T'
}

test_bad_name_is_status_2() {
    assert_rc 2 'data.map.declare 1bad'
    assert_rc 2 'data.map.declare "a-b"'
    assert_rc 2 'data.map.declare ""'
}

# Maps named like the locals data.map.* once had (declare: name, item; undeclare: item; readonly: decl,
# word): an unprefixed local would hide the caller's data.map.
test_names_of_old_locals() {
    for _m in name item decl word; do
        assert_ok "data.map.declare $_m" "declare $_m"
        data.map.set "$_m" k "v$_m"
        data.map.get "$_m" k _r
        assert_eq "v$_m" "$_r" "get $_m"
        assert_ok "data.map.undeclare $_m" "undeclare $_m"
        assert_rc 1 "data.map.ismap $_m" "$_m is gone"
    done
    data.map.declare decl; data.map.set decl k v
    assert_ok 'data.map.readonly decl'
    assert_rc 1 'data.map.set decl k z'
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/data/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=250 ;;
        *) _budget=100 ;;
    esac
    # a fresh name each call: declaring a name twice now fails
    _i=0
    assert_perf "$_budget" 200 'data.map.declare "T$_i"; _i=$((_i + 1))' 'data.map.declare'
}
