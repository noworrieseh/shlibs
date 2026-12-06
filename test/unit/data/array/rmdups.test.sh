# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_removes_repeats_keeping_the_first() {
    data.array.declare a b a b c a d
    data.array.rmdups a
    assert_eq "b|a|c|d|" "$(contents a)"
}

test_no_duplicates_is_unchanged() {
    data.array.declare a x y z
    data.array.rmdups a
    assert_eq "x|y|z|" "$(contents a)"
}

test_empty_array() {
    data.array.declare a
    data.array.rmdups a
    assert_eq "" "$(contents a)"
}

test_empty_strings_are_ordinary_elements() {
    data.array.declare a '' x '' y
    data.array.rmdups a
    assert_eq "|x|y|" "$(contents a)"
}

test_elements_that_look_like_patterns_are_compared_literally() {
    data.array.declare a '*' a '?' '*' '[ab]' a
    data.array.rmdups a
    assert_eq "*|a|?|[ab]|" "$(contents a)"
}

test_spaces_matter() {
    data.array.declare a 'a b' 'a  b' 'a b'
    data.array.rmdups a
    assert_eq "a b|a  b|" "$(contents a)"
}

test_bad_name_is_rejected() {
    assert_rc 2 "data.array.rmdups 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a x y x; data.array.rmdups a; data.array.length a n; echo "$n"; }
    assert_out 2 'shlibs.compat f'
}

# a name that is not an array (a scalar, a map, nothing) is refused with status 2 and left alone, as in
# every shell; data.map.* refuses a non-map the same way
test_not_an_array_is_status_2() {
    data.array.isarray naa_src || data.array.global naa_src 1
    naa_s=keep; data.map.ismap naa_m || data.map.global naa_m; data.map.set naa_m 0 zero
    assert_rc 2 'data.array.rmdups naa_s' "scalar"
    assert_eq keep "$naa_s" "scalar unchanged"
    assert_rc 2 'data.array.rmdups naa_m' "map"
    data.map.get naa_m 0 naa_v; assert_eq zero "$naa_v" "map unchanged"
    assert_rc 2 'data.array.rmdups naa_unset' "unset"
}

test_argument_count() {
    data.array.global ac_A
    data.array.fill ac_A a b
    assert_rc 2 'data.array.rmdups' "too few"
    assert_rc 2 'data.array.rmdups ac_A x' "too many"
    assert_eq "a|b|" "$(contents ac_A)" "unchanged"
}

# ---- performance ------------------------------------------------------------

# Quadratic in the array length today.
test_perf() {
    i=0; while [ "$i" -lt 50 ]; do data.array.append a "e$((i * 7 % 37))"; i=$((i + 1)); done
    assert_perf 25000 10 'data.array.rmdups a' 'rmdups 50'
}
