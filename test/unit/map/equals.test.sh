# import: map

setup() { map.declare T; map.set T color blue; map.set T e ""; map.set T 'a b' 'x y'; map.set T g '*'; }

test_equal_value() { assert_ok 'map.equals T color blue'; }
test_different_value() { assert_rc 1 'map.equals T color red'; }
test_prefix_of_the_value_is_not_equal() { assert_rc 1 'map.equals T color blu'; }
test_longer_string_is_not_equal() { assert_rc 1 'map.equals T color blues'; }
test_case_matters() { assert_rc 1 'map.equals T color Blue'; }
test_empty_value() {
    assert_ok "map.equals T e ''"
    assert_rc 1 'map.equals T e x'
}
test_missing_key_is_not_equal_to_empty() { assert_rc 1 "map.equals T nosuch ''"; }
test_empty_key() { assert_rc 1 "map.equals T '' ''"; }
test_key_and_value_with_spaces() { assert_ok "map.equals T 'a b' 'x y'"; }
test_string_is_not_a_pattern() {
    assert_rc 1 "map.equals T color 'b*'"
    assert_rc 1 "map.equals T color '[b]lue'"
    assert_ok "map.equals T g '*'"
}
test_after_set_and_delete() {
    map.set T color red
    assert_ok 'map.equals T color red'
    map.delete T color
    assert_rc 1 "map.equals T color red"
}
test_alias_on_the_map() { assert_ok 'T.equals color blue'; }
test_works_on_a_readonly_map() {
    map.copy T R
    map.readonly R
    assert_ok 'map.equals R color blue'
}
test_wrong_arguments() {
    assert_rc 2 'map.equals T color'
    assert_rc 2 "map.equals 'bad name' color blue"
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=250 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 500 'map.equals T color blue'
}
