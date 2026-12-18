# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map

setup() { data.map.declare T; data.map.set T color blue; data.map.set T e ""; data.map.set T 'a b' 1; }

test_existing_key() { assert_ok 'data.map.has T color'; }
test_missing_key() { assert_rc 1 'data.map.has T nosuch'; }
test_key_with_empty_value_exists() { assert_ok 'data.map.has T e'; }
test_key_with_space() { assert_ok "data.map.has T 'a b'"; }
test_prefix_of_a_key_is_not_a_key() { assert_rc 1 "data.map.has T a"; }
test_empty_key_is_not_a_key() {
    assert_rc 1 "data.map.has T ''"
}

test_empty_key_on_empty_array() {
    data.map.declare E
    assert_rc 1 "data.map.has E ''"
}

test_after_delete() {
    data.map.delete T color
    assert_rc 1 'data.map.has T color'
}

test_other_array_is_separate() {
    data.map.declare U
    assert_rc 1 'data.map.has U color'
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/data/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=100 ;;
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 500 'data.map.has T color'
}
