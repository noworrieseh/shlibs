# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_counts_elements() {
    data.array.declare a x y z
    assert_out 3 'data.array.length a'
}

test_empty_array() {
    data.array.declare a
    assert_out 0 'data.array.length a'
}

test_elements_with_spaces_and_empty_strings_count_once() {
    data.array.declare a 'a b' '' "x
y"
    data.array.length a n
    assert_eq 3 "$n"
}

test_into_variable() {
    data.array.declare a 1 2
    data.array.length a n
    assert_eq 2 "$n"
}

test_undeclared_array_is_status_2() {
    n=keep
    assert_rc 2 'data.array.length nosuchvar n'
    assert_eq keep "$n" "OUTVAR left alone"
}

test_bad_names_are_rejected() {
    assert_rc 2 "data.array.length 'bad name'"
    assert_rc 2 "data.array.length ''"
    data.array.declare a x
    assert_rc 2 "data.array.length a 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p q r s; data.array.length a n; echo "$n"; }
    assert_out 4 'shlibs.compat f'
}

# a name that is not an array (a scalar, a map, nothing) is refused with status 2 and left alone, as in
# every shell; data.map.* refuses a non-map the same way
test_not_an_array_is_status_2() {
    data.array.isarray naa_src || data.array.global naa_src 1
    naa_s=keep; data.map.ismap naa_m || data.map.global naa_m; data.map.set naa_m 0 zero
    assert_rc 2 'data.array.length naa_s n' "scalar"
    assert_eq keep "$naa_s" "scalar unchanged"
    assert_rc 2 'data.array.length naa_m n' "map"
    data.map.get naa_m 0 naa_v; assert_eq zero "$naa_v" "map unchanged"
    assert_rc 2 'data.array.length naa_unset n' "unset"
}

test_argument_count() {
    data.array.global ac_A
    data.array.fill ac_A a b
    assert_rc 2 'data.array.length' "too few"
    assert_rc 2 'data.array.length ac_A v x' "too many"
    assert_eq "a|b|" "$(contents ac_A)" "unchanged"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a x y z
    assert_perf 100 500 'data.array.length a v'
}
