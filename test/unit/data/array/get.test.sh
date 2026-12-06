# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_by_index() {
    data.array.declare a x y z
    data.array.get a 0 v; assert_eq x "$v" "0"
    data.array.get a 1 v; assert_eq y "$v" "1"
    data.array.get a 2 v; assert_eq z "$v" "2"
}

test_negative_index_counts_from_the_end() {
    data.array.declare a x y z
    data.array.get a -1 v; assert_eq z "$v" "-1"
    data.array.get a -3 v; assert_eq x "$v" "-3"
}

test_prints_without_an_output_variable() {
    data.array.declare a x y
    assert_out y 'data.array.get a 1'
}

test_out_of_range_fails_and_clears_the_variable() {
    data.array.declare a x y
    v=STALE
    data.array.get a 2 v
    assert_eq 1 "$?"
    assert_eq "" "$v"
    v=STALE
    data.array.get a -3 v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_empty_array() {
    data.array.declare a
    assert_rc 1 'data.array.get a 0'
}

test_elements_with_spaces_newlines_and_empty_strings() {
    data.array.declare a 'a  b' '' "x
y"
    data.array.get a 0 v; assert_eq 'a  b' "$v"
    data.array.get a 1 v; assert_eq '' "$v"
    data.array.get a 2 v; assert_eq "x
y" "$v"
}

test_bad_arguments_are_rejected() {
    data.array.declare a x
    assert_rc 2 "data.array.get 'bad name' 0"
    assert_rc 2 "data.array.get a abc"
    assert_rc 2 "data.array.get a ''"
    assert_rc 2 "data.array.get a 1.5"
    assert_rc 2 "data.array.get a 0 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p q r; data.array.get a 0 x; data.array.get a -1 y; echo "$x$y"; }
    assert_out "pr" 'shlibs.compat f'
}

# a name that is not an array (a scalar, a map, nothing) is refused with status 2 and left alone, as in
# every shell; data.map.* refuses a non-map the same way
test_not_an_array_is_status_2() {
    data.array.isarray naa_src || data.array.global naa_src 1
    naa_s=keep; data.map.ismap naa_m || data.map.global naa_m; data.map.set naa_m 0 zero
    assert_rc 2 'data.array.get naa_s 0 v' "scalar"
    assert_eq keep "$naa_s" "scalar unchanged"
    assert_rc 2 'data.array.get naa_m 0 v' "map"
    data.map.get naa_m 0 naa_v; assert_eq zero "$naa_v" "map unchanged"
    assert_rc 2 'data.array.get naa_unset 0 v' "unset"
}

ix_reset() { data.array.isarray ix_A || data.array.global ix_A; data.array.fill ix_A a b c d e f g h i j; }

# an index is read as a decimal integer in every shell: leading zeros (08 is not a bad octal number),
# -0, a + sign; a huge one is out of range (status 1), never an arithmetic error
test_index_forms() {
    ix_reset
    data.array.get ix_A 08 v;   assert_eq 0 $? "08";  assert_eq i "$v" "08"
    data.array.get ix_A 007 v;  assert_eq h "$v" "007"
    data.array.get ix_A -08 v;  assert_eq c "$v" "-08"
    data.array.get ix_A -0 v;   assert_eq a "$v" "-0"
    data.array.get ix_A +3 v;   assert_eq d "$v" "+3"
    v=STALE; data.array.get ix_A 99999999999999999999 v; assert_eq 1 $? "huge"; assert_eq "" "$v" "huge"
    v=STALE; data.array.get ix_A -99999999999999999999 v; assert_eq 1 $? "-huge"; assert_eq "" "$v" "-huge"
    data.array.get ix_A 1234567890 v; assert_eq 1 $? "10 digits"
    for _x in - + -- +-1 0x1 ' 1' '1 ' 1e3; do assert_rc 2 "data.array.get ix_A '$_x' v" "[$_x]"; done
}
test_argument_count() {
    ix_reset
    assert_rc 2 'data.array.get ix_A'
    assert_rc 2 'data.array.get ix_A 0 v extra'
    assert_rc 2 'data.array.get'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a x y z
    assert_perf 250 500 'data.array.get a 1 v'
}
