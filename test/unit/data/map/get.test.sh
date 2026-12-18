# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map

setup() { data.map.declare T; data.map.set T color blue; data.map.set T qty 5; }

test_into_variable() {
    data.map.get T color r
    assert_eq blue "$r"
}

test_prints_without_output_variable() {
    assert_out blue 'data.map.get T color'
}

test_missing_key_clears_the_variable() {
    r=STALE
    data.map.get T nosuch r
    assert_eq "" "$r"
}

test_missing_key_prints_nothing() {
    assert_out "" 'data.map.get T nosuch'
}

test_output_variable_can_be_a_local() {
    _f() { local v; data.map.get T color v; echo "$v"; }
    assert_out blue '_f'
    assert_empty "${v-}" "global v must not be set"
}

test_output_variable_may_use_internal_names() {
    data.map.get T color _arr
    assert_eq blue "$_arr" "variable named _arr"
    data.map.get T qty _dest
    assert_eq 5 "$_dest" "variable named _dest"
}

test_array_may_use_internal_names() {
    data.map.declare _arr
    data.map.set _arr x 1
    data.map.get _arr x r
    assert_eq 1 "$r"
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/data/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=250 ;;
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 500 'data.map.get T color r'
}
