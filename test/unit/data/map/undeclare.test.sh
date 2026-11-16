# import: data.map

test_array_no_longer_exists() {
    data.map.declare T
    data.map.set T a 1
    data.map.undeclare T
    assert_rc 1 'data.map.ismap T'
    assert_rc 2 'data.map.has T a'
}


test_can_declare_again() {
    data.map.declare T
    data.map.set T a 1
    data.map.undeclare T
    data.map.declare T
    data.map.keys T K
    set -- $K
    assert_eq 0 "$#" "new array is empty"
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/data/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=500 ;;
        *) _budget=250 ;;
    esac
    assert_perf "$_budget" 200 'data.map.declare T; data.map.undeclare T' 'declare + undeclare'
}
