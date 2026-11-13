# import: map

test_declared_array_starts_empty() {
    map.declare T
    map.keys T K
    set -- $K
    assert_eq 0 "$#" "key count"
}

test_instance_aliases_are_created() {
    map.declare T
    run 'T.set color blue'
    assert_eq 0 "$RC" "T.set rc"
    run 'T.get color r'
    assert_eq blue "$r" "T.get"
    run 'T.has color'
    assert_eq 0 "$RC" "T.has rc"
}

test_two_arrays_are_independent() {
    map.declare A1
    map.declare A2
    map.set A1 k one
    map.set A2 k two
    map.get A1 k v1
    map.get A2 k v2
    assert_eq one "$v1"
    assert_eq two "$v2"
}

test_array_names_sharing_a_prefix_do_not_collide() {
    map.declare A
    map.declare A_B
    map.set A B_x one
    map.set A_B x two
    map.get A B_x v1
    map.get A_B x v2
    assert_eq one "$v1" "array A"
    assert_eq two "$v2" "array A_B"
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3) _budget=250 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 200 'map.declare T'
}
