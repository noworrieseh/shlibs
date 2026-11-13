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

test_works_when_ksh_arrays_is_set() {
    skip_on "bash bash3" "ksh_arrays is a zsh option" && return 0
    array.declare T
    array.set T alpha 1
    array.set T beta 2
    setopt localoptions ksh_arrays
    array.keys T K
    assert_contains " ${K[*]} " " alpha "
    assert_contains " ${K[*]} " " beta "
    array.values T V
    assert_contains " ${V[*]} " " 1 "
    array.clear T
    array.keys T K2
    assert_eq 0 "${#K2[@]}" "keys after clear"
}
