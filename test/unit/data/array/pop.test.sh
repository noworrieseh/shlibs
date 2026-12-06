# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_removes_and_returns_the_first_element() {
    data.array.declare a x y z
    data.array.pop a v
    assert_eq x "$v"
    assert_eq "y|z|" "$(contents a)"
}

test_prints_without_an_output_variable() {
    data.array.declare a x y
    assert_out x 'data.array.pop a'
}

test_empty_array_fails_and_clears_the_variable() {
    data.array.declare a
    v=STALE
    data.array.pop a v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_pop_everything() {
    data.array.declare a 1 2 3
    data.array.pop a x; data.array.pop a y; data.array.pop a z
    assert_eq "1 2 3" "$x $y $z"
    data.array.length a n
    assert_eq 0 "$n"
}

test_elements_with_spaces_newlines_and_empty_strings() {
    data.array.declare a 'a b' '' "x
y"
    data.array.pop a v
    assert_eq "a b" "$v"
    data.array.pop a v
    assert_eq "" "$v"
    assert_eq "x
y|" "$(contents a)"
}

test_push_then_pop_is_a_stack() {
    data.array.declare a
    data.array.push a 1; data.array.push a 2
    data.array.pop a v; assert_eq 2 "$v"
    data.array.push a 3
    data.array.pop a v; assert_eq 3 "$v"
    data.array.pop a v; assert_eq 1 "$v"
}

test_bad_names_are_rejected() {
    assert_rc 2 "data.array.pop 'bad name'"
    data.array.declare a x
    assert_rc 2 "data.array.pop a 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p q r; data.array.pop a v; data.array.length a n; echo "$v $n"; }
    assert_out "p 2" 'shlibs.compat f'
}

# a name that is not an array (a scalar, a map, nothing) is refused with status 2 and left alone, as in
# every shell; data.map.* refuses a non-map the same way
test_not_an_array_is_status_2() {
    data.array.isarray naa_src || data.array.global naa_src 1
    naa_s=keep; data.map.ismap naa_m || data.map.global naa_m; data.map.set naa_m 0 zero
    assert_rc 2 'data.array.pop naa_s v' "scalar"
    assert_eq keep "$naa_s" "scalar unchanged"
    assert_rc 2 'data.array.pop naa_m v' "map"
    data.map.get naa_m 0 naa_v; assert_eq zero "$naa_v" "map unchanged"
    assert_rc 2 'data.array.pop naa_unset v' "unset"
}

test_argument_count() {
    data.array.global ac_A
    data.array.fill ac_A a b
    assert_rc 2 'data.array.pop' "too few"
    assert_rc 2 'data.array.pop ac_A v x' "too many"
    assert_eq "a|b|" "$(contents ac_A)" "unchanged"
}

# ---- performance ------------------------------------------------------------

# Measured on a 1000-element array, so a cost that grows with the length shows.
test_perf() {
    data.array.declare a; i=0; while [ $i -lt 1000 ]; do data.array.append a $i; i=$((i + 1)); done
    assert_perf 5000 100 'data.array.pop a v' 'pop from 1000'
}
