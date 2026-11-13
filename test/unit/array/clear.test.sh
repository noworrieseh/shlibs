# import: array

test_removes_every_key() {
    array.declare T
    array.set T a 1; array.set T b 2; array.set T c 3
    array.clear T
    array.keys T K
    set -- $K
    assert_eq 0 "$#"
    assert_rc 1 'array.has T a'
}

test_usable_after_clear() {
    array.declare T
    array.set T a 1
    array.clear T
    array.set T a 2
    array.get T a r
    assert_eq 2 "$r"
}

test_clear_empty_array() {
    array.declare T
    assert_ok 'array.clear T'
}

test_other_arrays_untouched() {
    array.declare T; array.declare U
    array.set T a 1; array.set U a 2
    array.clear T
    array.get U a r
    assert_eq 2 "$r"
}

test_keys_with_spaces() {
    xfail_on "bash bash3" "clear loops over the space-joined key list, so keys containing spaces survive"
    array.declare T
    array.set T 'a b' 1
    array.clear T
    assert_rc 1 "array.has T 'a b'"
}
