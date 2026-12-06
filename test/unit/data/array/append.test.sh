# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_appends_one_element() {
    data.array.declare a x
    data.array.append a y
    assert_eq "x|y|" "$(contents a)"
}

test_appends_several_in_order() {
    data.array.declare a
    data.array.append a 1 2 3
    assert_eq "1|2|3|" "$(contents a)"
}

test_elements_with_spaces_newlines_and_empty_strings() {
    data.array.declare a
    data.array.append a 'a b' '' "x
y" '*'
    assert_eq "a b||x
y|*|" "$(contents a)"
}

test_appending_nothing_changes_nothing() {
    data.array.declare a x
    assert_ok 'data.array.append a'
    assert_eq "x|" "$(contents a)"
}

test_append_to_an_undeclared_array_is_status_2() {
    data.array.global fresh
    data.array.undeclare fresh 2>/dev/null
    assert_rc 2 'data.array.append fresh one'
    assert_rc 1 'data.array.isarray fresh' "not created"
    data.array.global fresh; data.array.append fresh one
    assert_eq "one|" "$(contents fresh)" "after data.array.global"
}

test_bad_name_is_rejected() {
    assert_rc 2 "data.array.append 'bad name' x"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p; data.array.append a q r; contents a; }
    assert_out "p|q|r|" 'shlibs.compat f'
}

# a name that is not an array (a scalar, a map, nothing) is refused with status 2 and left alone, as in
# every shell; data.map.* refuses a non-map the same way
test_not_an_array_is_status_2() {
    data.array.isarray naa_src || data.array.global naa_src 1
    naa_s=keep; data.map.ismap naa_m || data.map.global naa_m; data.map.set naa_m 0 zero
    assert_rc 2 'data.array.append naa_s v' "scalar"
    assert_eq keep "$naa_s" "scalar unchanged"
    assert_rc 2 'data.array.append naa_m v' "map"
    data.map.get naa_m 0 naa_v; assert_eq zero "$naa_v" "map unchanged"
    assert_rc 2 'data.array.append naa_unset v' "unset"
}

test_argument_count() {
    data.array.global ac_A
    data.array.fill ac_A a b
    assert_rc 2 'data.array.append' "too few"
    assert_eq "a|b|" "$(contents ac_A)" "unchanged"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a
    assert_perf 50 500 'data.array.append a x'
}
