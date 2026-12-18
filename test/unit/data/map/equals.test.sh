# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map

setup() { data.map.declare T; data.map.set T color blue; data.map.set T e ""; data.map.set T 'a b' 'x y'; data.map.set T g '*'; }

test_equal_value() { assert_ok 'data.map.equals T color blue'; }
test_different_value() { assert_rc 1 'data.map.equals T color red'; }
test_prefix_of_the_value_is_not_equal() { assert_rc 1 'data.map.equals T color blu'; }
test_longer_string_is_not_equal() { assert_rc 1 'data.map.equals T color blues'; }
test_case_matters() { assert_rc 1 'data.map.equals T color Blue'; }
test_empty_value() {
    assert_ok "data.map.equals T e ''"
    assert_rc 1 'data.map.equals T e x'
}
test_missing_key_is_not_equal_to_empty() { assert_rc 1 "data.map.equals T nosuch ''"; }
test_empty_key() { assert_rc 1 "data.map.equals T '' ''"; }
test_key_and_value_with_spaces() { assert_ok "data.map.equals T 'a b' 'x y'"; }
test_string_is_not_a_pattern() {
    assert_rc 1 "data.map.equals T color 'b*'"
    assert_rc 1 "data.map.equals T color '[b]lue'"
    assert_ok "data.map.equals T g '*'"
}
test_after_set_and_delete() {
    data.map.set T color red
    assert_ok 'data.map.equals T color red'
    data.map.delete T color
    assert_rc 1 "data.map.equals T color red"
}
test_works_on_a_readonly_map() {
    data.map.copy T R
    data.map.readonly R
    assert_ok 'data.map.equals R color blue'
}
test_wrong_arguments() {
    assert_rc 2 'data.map.equals T color'
    assert_rc 2 "data.map.equals 'bad name' color blue"
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/data/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=250 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 500 'data.map.equals T color blue'
}
