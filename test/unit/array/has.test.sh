# import: array

setup() { array.declare T; array.set T color blue; array.set T e ""; array.set T 'a b' 1; }

test_existing_key() { assert_ok 'array.has T color'; }
test_missing_key() { assert_rc 1 'array.has T nosuch'; }
test_key_with_empty_value_exists() { assert_ok 'array.has T e'; }
test_key_with_space() { assert_ok "array.has T 'a b'"; }
test_prefix_of_a_key_is_not_a_key() { assert_rc 1 "array.has T a"; }
test_empty_key_is_not_a_key() {
    xfail_on "bash3" "bash3 has reports an empty key as present (compares against the blank line from keys)"
    assert_rc 1 "array.has T ''"
}

test_empty_key_on_empty_array() {
    xfail_on "bash3" "bash3 has reports an empty key as present (compares against the blank line from keys)"
    array.declare E
    assert_rc 1 "array.has E ''"
}

test_after_delete() {
    array.delete T color
    assert_rc 1 'array.has T color'
}

test_other_array_is_separate() {
    array.declare U
    assert_rc 1 'array.has U color'
}
