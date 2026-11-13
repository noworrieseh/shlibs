# import: array

# keys_of ARRAY: sets KN (count) and KL (" k1 k2 ... ")
keys_of() { array.keys "$1" __K; set -- $__K; KN=$#; KL=" $* "; }

test_lists_every_key() {
    array.declare T
    array.set T color blue
    array.set T size large
    array.set T qty 5
    keys_of T
    assert_eq 3 "$KN"
    assert_contains "$KL" " color "
    assert_contains "$KL" " size "
    assert_contains "$KL" " qty "
}

test_empty_array() {
    array.declare T
    keys_of T
    assert_eq 0 "$KN"
}

test_deleted_key_is_gone() {
    array.declare T
    array.set T a 1; array.set T b 2
    array.delete T a
    keys_of T
    assert_eq 1 "$KN"
    assert_contains "$KL" " b "
}

test_prints_without_output_variable() {
    array.declare T
    array.set T only 1
    assert_out only 'array.keys T'
}
