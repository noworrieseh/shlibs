# import: array

setup() { array.declare T; array.set T color blue; array.set T qty 5; }

test_into_variable() {
    array.get T color r
    assert_eq blue "$r"
}

test_prints_without_output_variable() {
    assert_out blue 'array.get T color'
}

test_missing_key_clears_the_variable() {
    xfail_on "bash3" "bash3 get leaves the output variable unchanged for a missing key"
    r=STALE
    array.get T nosuch r
    assert_eq "" "$r"
}

test_missing_key_prints_nothing() {
    assert_out "" 'array.get T nosuch'
}

test_output_variable_can_be_a_local() {
    _f() { local v; array.get T color v; echo "$v"; }
    assert_out blue '_f'
    assert_empty "${v-}" "global v must not be set"
}

test_output_variable_may_use_internal_names() {
    array.get T color _arr
    assert_eq blue "$_arr" "variable named _arr"
    array.get T qty _dest
    assert_eq 5 "$_dest" "variable named _dest"
}

test_array_may_use_internal_names() {
    array.declare _arr
    array.set _arr x 1
    array.get _arr x r
    assert_eq 1 "$r"
}
