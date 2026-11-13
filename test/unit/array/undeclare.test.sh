# import: array

test_array_no_longer_exists() {
    array.declare T
    array.set T a 1
    array.undeclare T
    assert_rc 1 'array.has T a'
}

test_instance_aliases_are_removed() {
    array.declare T
    array.undeclare T
    run_allow_missing 'T.get a r'
    [ "$RC" -ne 0 ] || fail "T.get should no longer exist"
}

test_can_declare_again() {
    array.declare T
    array.set T a 1
    array.undeclare T
    array.declare T
    array.keys T K
    set -- $K
    assert_eq 0 "$#" "new array is empty"
}
