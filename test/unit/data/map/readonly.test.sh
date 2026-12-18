# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map
# import: data.array

setup() { data.map.declare R; data.map.set R k v; data.map.set R 'a b' 2; data.map.readonly R; }

test_reads_still_work() {
    data.map.get R k r;     assert_eq v "$r"
    assert_ok 'data.map.has R k'
    data.array.local K
    local keys
    data.map.keys R K;      data.array.join K ' ' keys; assert_contains "$keys" k
    data.array.local V
    local values
    data.map.values R V;    data.array.join V ' ' values; assert_contains "$values" v
}

test_set_existing_key_fails() {
    assert_rc 1 'data.map.set R k z'
    data.map.get R k r
    assert_eq v "$r" "value unchanged"
}

test_set_new_key_fails() {
    assert_rc 1 'data.map.set R new z'
    assert_rc 1 'data.map.has R new'
}

test_delete_fails() {
    assert_rc 1 'data.map.delete R k'
    assert_ok 'data.map.has R k'
}

test_clear_fails() {
    assert_rc 1 'data.map.clear R'
    assert_ok "data.map.has R 'a b'"
}

test_undeclare_fails() {
    assert_rc 1 'data.map.undeclare R'
    data.map.get R k r
    assert_eq v "$r"
}

# A failed write returns; it must not abort the caller (the shell's own readonly error does that in
# bash 5) nor exit the shell (it does that in POSIX sh).
test_caller_carries_on() {
    f() { data.map.set R k z; echo "after $?"; }
    run 'f; echo next'
    assert_eq "after 1
next" "$OUTL"
}

test_twice_is_fine() {
    assert_ok 'data.map.readonly R'
}

test_other_maps_stay_writable() {
    data.map.declare W
    assert_ok 'data.map.set W k z'
    data.map.get W k r
    assert_eq z "$r"
}

test_not_a_map_is_status_2() {
    assert_rc 2 'data.map.readonly NOPE'
    S='-A x'
    assert_rc 2 'data.map.readonly S'
}

test_bad_name_is_status_2() {
    assert_rc 2 'data.map.readonly 1bad'
    assert_rc 2 'data.map.readonly ""'
}

test_empty_map() {
    data.map.declare E
    assert_ok 'data.map.readonly E'
    assert_rc 1 'data.map.set E k v'
}

# ---- performance ------------------------------------------------------------

# A fresh map each call: readonly cannot be undone.
test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=500 ;;   # emulated: readonly on each item variable
        *)        _budget=2000 ;;  # native: one typeset -p in a command substitution (a fork)
    esac
    _i=0
    assert_perf "$_budget" 20 'data.map.declare "P$_i"; data.map.set "P$_i" a 1; data.map.readonly "P$_i"; _i=$((_i + 1))' 'declare + set + readonly'
}
