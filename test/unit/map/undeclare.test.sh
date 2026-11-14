# import: map

test_array_no_longer_exists() {
    map.declare T
    map.set T a 1
    map.undeclare T
    assert_rc 1 'map.ismap T'
    assert_rc 2 'map.has T a'
}

test_instance_aliases_are_removed() {
    map.declare T
    map.undeclare T
    run_allow_missing 'T.get a r'
    [ "$RC" -ne 0 ] || fail "T.get should no longer exist"
}

test_can_declare_again() {
    map.declare T
    map.set T a 1
    map.undeclare T
    map.declare T
    map.keys T K
    set -- $K
    assert_eq 0 "$#" "new array is empty"
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=500 ;;
        *) _budget=250 ;;
    esac
    assert_perf "$_budget" 200 'map.declare T; map.undeclare T' 'declare + undeclare'
}
