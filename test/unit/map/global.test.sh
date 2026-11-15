# import: map

test_creates_an_empty_map() {
    map.global G
    assert_ok 'map.ismap G'
    map.keys G K
    assert_eq '' "$K"
}

test_outlives_the_function() {
    _f() { map.global FG; map.set FG k v; }
    _f
    assert_ok 'map.ismap FG'
    map.get FG k R
    assert_eq v "$R"
}

test_taken_name_is_status_1() {
    map.global G
    map.set G k v
    assert_rc 1 'map.global G'
    map.get G k R; assert_eq v "$R" "the map is untouched"
    S=scalar
    assert_rc 1 'map.global S'
    assert_eq scalar "$S"
}

test_declare_is_the_same_function() {
    map.declare D
    assert_ok 'map.ismap D'
    assert_rc 1 'map.declare D'
    assert_rc 1 'map.global D'
}

test_bad_name_is_status_2() {
    assert_rc 2 'map.global 1bad'
    assert_rc 2 'map.global ""'
}

test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=250 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 200 'map.global PG; map.undeclare PG' 'global + undeclare'
}
