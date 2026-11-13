# import: array

setup() { array.declare T; array.set T a 1; array.set T b 2; array.set T c 3; }

test_removes_only_that_key() {
    array.delete T b
    assert_rc 1 'array.has T b'
    assert_ok 'array.has T a'
    assert_ok 'array.has T c'
    array.get T c r
    assert_eq 3 "$r"
}

test_missing_key_is_harmless() {
    run 'array.delete T nosuch'
    assert_ok 'array.has T a'
}

test_can_set_again_after_delete() {
    array.delete T a
    array.set T a 9
    array.get T a r
    assert_eq 9 "$r"
}

test_delete_everything() {
    array.delete T a; array.delete T b; array.delete T c
    array.keys T K
    set -- $K
    assert_eq 0 "$#"
    array.set T z 1
    array.get T z r
    assert_eq 1 "$r"
}

test_key_with_space() {
    array.set T 'x y' 1
    array.delete T 'x y'
    assert_rc 1 "array.has T 'x y'"
}
