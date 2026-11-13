# import: array

values_of() { array.values "$1" __V; set -- $__V; VN=$#; VL=" $* "; }

test_lists_every_value() {
    xfail_on "zsh" "zsh values stores one space-joined string, not an array, so an unquoted $var is not word-split (keys does return an array)"
    array.declare T
    array.set T color blue
    array.set T size large
    array.set T qty 5
    values_of T
    assert_eq 3 "$VN"
    assert_contains "$VL" " blue "
    assert_contains "$VL" " large "
    assert_contains "$VL" " 5 "
}

test_empty_array() {
    array.declare T
    values_of T
    assert_eq 0 "$VN"
}

test_value_follows_overwrite() {
    array.declare T
    array.set T k one
    array.set T k two
    values_of T
    assert_eq 1 "$VN"
    assert_contains "$VL" " two "
}
