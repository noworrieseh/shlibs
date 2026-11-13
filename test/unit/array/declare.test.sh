# import: array

test_declared_array_starts_empty() {
    array.declare T
    array.keys T K
    set -- $K
    assert_eq 0 "$#" "key count"
}

test_instance_aliases_are_created() {
    array.declare T
    run 'T.set color blue'
    assert_eq 0 "$RC" "T.set rc"
    run 'T.get color r'
    assert_eq blue "$r" "T.get"
    run 'T.has color'
    assert_eq 0 "$RC" "T.has rc"
}

test_two_arrays_are_independent() {
    array.declare A1
    array.declare A2
    array.set A1 k one
    array.set A2 k two
    array.get A1 k v1
    array.get A2 k v2
    assert_eq one "$v1"
    assert_eq two "$v2"
}

test_array_names_sharing_a_prefix_do_not_collide() {
    array.declare A
    array.declare A_B
    array.set A B_x one
    array.set A_B x two
    array.get A B_x v1
    array.get A_B x v2
    assert_eq one "$v1" "array A"
    assert_eq two "$v2" "array A_B"
}
