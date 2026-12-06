# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_joins_with_a_separator() {
    data.array.declare a x y z
    data.array.join a , j
    assert_eq "x,y,z" "$j"
}

test_prints_without_an_output_variable() {
    data.array.declare a 1 2 3
    assert_out "1-2-3" 'data.array.join a -'
}

test_single_element_and_empty_array() {
    data.array.declare a only
    data.array.join a , j; assert_eq only "$j"
    data.array.declare b
    data.array.join b , j; assert_eq "" "$j"
}

test_separator_may_be_empty_or_several_characters() {
    data.array.declare a x y z
    data.array.join a '' j;      assert_eq xyz "$j"
    data.array.join a ' :: ' j;  assert_eq "x :: y :: z" "$j"
}

test_elements_with_spaces_empty_strings_and_globs() {
    data.array.declare a 'a b' '' '*' "x
y"
    data.array.join a '|' j
    assert_eq "a b||*|x
y" "$j"
}

# a short SEPARATOR is joined with IFS (join.bash): the caller's IFS is left as it was
test_leaves_ifs_alone() {
    local saved=$IFS
    data.array.declare a x y
    IFS=:
    data.array.join a , j
    assert_eq "x,y" "$j"
    assert_eq : "$IFS"
    IFS=$saved
}

test_bad_names_are_rejected() {
    assert_rc 2 "data.array.join 'bad name' ,"
    data.array.declare a x
    assert_rc 2 "data.array.join a , 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p q r; data.array.join a + j; echo "$j"; }
    assert_out "p+q+r" 'shlibs.compat f'
}

# a name that is not an array (a scalar, a map, nothing) is refused with status 2 and left alone, as in
# every shell; data.map.* refuses a non-map the same way
test_not_an_array_is_status_2() {
    data.array.isarray naa_src || data.array.global naa_src 1
    naa_s=keep; data.map.ismap naa_m || data.map.global naa_m; data.map.set naa_m 0 zero
    assert_rc 2 'data.array.join naa_s , v' "scalar"
    assert_eq keep "$naa_s" "scalar unchanged"
    assert_rc 2 'data.array.join naa_m , v' "map"
    data.map.get naa_m 0 naa_v; assert_eq zero "$naa_v" "map unchanged"
    assert_rc 2 'data.array.join naa_unset , v' "unset"
}

test_argument_count() {
    data.array.global ac_A
    data.array.fill ac_A a b
    assert_rc 2 'data.array.join ac_A' "too few"
    assert_rc 2 'data.array.join ac_A , v x' "too many"
    assert_eq "a|b|" "$(contents ac_A)" "unchanged"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a x y z
    assert_perf 500 200 'data.array.join a , v'
}
