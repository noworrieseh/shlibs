# import: data.map
# import: data.array

test_array_no_longer_exists() {
    data.map.declare T
    data.map.set T a 1
    data.map.undeclare T
    assert_rc 1 'data.map.ismap T'
    assert_rc 2 'data.map.has T a'
}


test_no_variable_is_left() {
    # the portable emulation is many variables (NAME__tab, NAME__n, NAME__t<B>, NAME__itemN_k/_v)
    data.map.declare UNDQ
    i=0
    while [ $i -lt 50 ]; do data.map.set UNDQ "k$i" "v$i"; i=$((i + 1)); done
    data.map.delete UNDQ k7
    data.map.undeclare UNDQ
    assert_no_vars UNDQ
}

test_can_declare_again() {
    data.map.declare T
    data.map.set T a 1
    data.map.undeclare T
    data.map.declare T
    data.array.local K
    local n
    data.map.keys T K
    data.array.length K n
    assert_eq 0 "$n" "new array is empty"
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
