# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_inserts_at_the_front() {
    data.array.declare a y z
    data.array.unshift a x
    assert_eq "x|y|z|" "$(contents a)"
}

test_several_keep_the_order_given() {
    data.array.declare a 3
    data.array.unshift a 1 2
    assert_eq "1|2|3|" "$(contents a)"
}

test_onto_an_empty_array() {
    data.array.declare a
    data.array.unshift a only
    assert_eq "only|" "$(contents a)"
}

test_elements_with_spaces_newlines_and_empty_strings() {
    data.array.declare a z
    data.array.unshift a 'a b' '' "x
y"
    assert_eq "a b||x
y|z|" "$(contents a)"
}

test_nothing_to_insert() {
    data.array.declare a x
    assert_ok 'data.array.unshift a'
    assert_eq "x|" "$(contents a)"
}

test_bad_name_is_rejected() {
    assert_rc 2 "data.array.unshift 'bad name' x"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a q r; data.array.unshift a p; contents a; }
    assert_out "p|q|r|" 'shlibs.compat f'
}

# a name that is not an array (a scalar, a map, nothing) is refused with status 2 and left alone, as in
# every shell; data.map.* refuses a non-map the same way
test_not_an_array_is_status_2() {
    data.array.isarray naa_src || data.array.global naa_src 1
    naa_s=keep; data.map.ismap naa_m || data.map.global naa_m; data.map.set naa_m 0 zero
    assert_rc 2 'data.array.unshift naa_s v' "scalar"
    assert_eq keep "$naa_s" "scalar unchanged"
    assert_rc 2 'data.array.unshift naa_m v' "map"
    data.map.get naa_m 0 naa_v; assert_eq zero "$naa_v" "map unchanged"
    assert_rc 2 'data.array.unshift naa_unset v' "unset"
}

test_argument_count() {
    data.array.global ac_A
    data.array.fill ac_A a b
    assert_rc 2 'data.array.unshift' "too few"
    assert_eq "a|b|" "$(contents ac_A)" "unchanged"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a
    case $TEST_SHELL in
        sh) _budget=5000 ;;   # portable default moves every element: about 720 us on macOS
        *) _budget=500 ;;
    esac
    assert_perf "$_budget" 200 'data.array.unshift a x' 'unshift up to 200'
}
