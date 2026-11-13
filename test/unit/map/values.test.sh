# import: map

values_of() { map.values "$1" __V; set -- $__V; VN=$#; VL=" $* "; }

test_lists_every_value() {
    map.declare T
    map.set T color blue
    map.set T size large
    map.set T qty 5
    values_of T
    assert_eq 3 "$VN"
    assert_contains "$VL" " blue "
    assert_contains "$VL" " large "
    assert_contains "$VL" " 5 "
}

test_empty_array() {
    map.declare T
    values_of T
    assert_eq 0 "$VN"
}

test_value_follows_overwrite() {
    map.declare T
    map.set T k one
    map.set T k two
    values_of T
    assert_eq 1 "$VN"
    assert_contains "$VL" " two "
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/map/DESIGN.md).
test_perf() {
    map.declare T; i=0; while [ "$i" -lt 50 ]; do map.set T "k$i" "v$i"; i=$((i + 1)); done
    case $TEST_SHELL in
        bash3|sh) _budget=5000 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'map.values T V' 'values of 50'
}
