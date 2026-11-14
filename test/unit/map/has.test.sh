# import: map

setup() { map.declare T; map.set T color blue; map.set T e ""; map.set T 'a b' 1; }

test_existing_key() { assert_ok 'map.has T color'; }
test_missing_key() { assert_rc 1 'map.has T nosuch'; }
test_key_with_empty_value_exists() { assert_ok 'map.has T e'; }
test_key_with_space() { assert_ok "map.has T 'a b'"; }
test_prefix_of_a_key_is_not_a_key() { assert_rc 1 "map.has T a"; }
test_empty_key_is_not_a_key() {
    assert_rc 1 "map.has T ''"
}

test_empty_key_on_empty_array() {
    map.declare E
    assert_rc 1 "map.has E ''"
}

test_after_delete() {
    map.delete T color
    assert_rc 1 'map.has T color'
}

test_other_array_is_separate() {
    map.declare U
    assert_rc 1 'map.has U color'
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=100 ;;
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 500 'map.has T color'
}
