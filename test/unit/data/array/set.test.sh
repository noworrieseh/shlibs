# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_replaces_an_element() {
    data.array.declare a x y z
    data.array.set a 1 NEW
    assert_eq "x|NEW|z|" "$(contents a)"
}

test_index_equal_to_the_length_appends() {
    data.array.declare a x y
    data.array.set a 2 z
    assert_eq "x|y|z|" "$(contents a)"
}

test_negative_index_counts_from_the_end() {
    data.array.declare a x y z
    data.array.set a -1 LAST
    assert_eq "x|y|LAST|" "$(contents a)"
}

test_index_beyond_the_end_fails_and_changes_nothing() {
    data.array.declare a x y
    data.array.set a 5 z
    assert_eq 1 "$?"
    data.array.set a -3 z
    assert_eq 1 "$?"
    assert_eq "x|y|" "$(contents a)"
}

test_values_may_hold_any_text() {
    data.array.declare a one
    data.array.set a 0 'say "hi" $HOME * `x` it'\''s'
    data.array.get a 0 v
    assert_eq 'say "hi" $HOME * `x` it'\''s' "$v"
    data.array.set a 0 ''
    data.array.get a 0 v
    assert_eq '' "$v"
}

test_set_on_an_empty_array_appends() {
    data.array.declare a
    data.array.set a 0 first
    assert_eq "first|" "$(contents a)"
}

test_bad_arguments_are_rejected() {
    data.array.declare a x
    assert_rc 2 "data.array.set 'bad name' 0 v"
    assert_rc 2 "data.array.set a abc v"
    assert_rc 2 "data.array.set a '' v"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p q; data.array.set a 1 Q; data.array.set a 2 r; contents a; }
    assert_out "p|Q|r|" 'shlibs.compat f'
}

# a name that is not an array (a scalar, a map, nothing) is refused with status 2 and left alone, as in
# every shell; data.map.* refuses a non-map the same way
test_not_an_array_is_status_2() {
    data.array.isarray naa_src || data.array.global naa_src 1
    naa_s=keep; data.map.ismap naa_m || data.map.global naa_m; data.map.set naa_m 0 zero
    assert_rc 2 'data.array.set naa_s 0 v' "scalar"
    assert_eq keep "$naa_s" "scalar unchanged"
    assert_rc 2 'data.array.set naa_m 0 v' "map"
    data.map.get naa_m 0 naa_v; assert_eq zero "$naa_v" "map unchanged"
    assert_rc 2 'data.array.set naa_unset 0 v' "unset"
}

ix_reset() { data.array.isarray ix_A || data.array.global ix_A; data.array.fill ix_A a b c d e f g h i j; }

test_index_forms() {
    ix_reset; data.array.set ix_A 08 X;  assert_eq "a|b|c|d|e|f|g|h|X|j|" "$(contents ix_A)" "08"
    ix_reset; data.array.set ix_A -0 X;  assert_eq "X|b|c|d|e|f|g|h|i|j|" "$(contents ix_A)" "-0"
    ix_reset; data.array.set ix_A 010 X; assert_eq "a|b|c|d|e|f|g|h|i|j|X|" "$(contents ix_A)" "010 is 10: appends"
    ix_reset; assert_rc 1 'data.array.set ix_A 99999999999999999999 X' "huge"
    assert_rc 1 'data.array.set ix_A -99999999999999999999 X' "-huge"
    assert_eq "a|b|c|d|e|f|g|h|i|j|" "$(contents ix_A)" "unchanged"
    assert_rc 2 "data.array.set ix_A 0x1 X"
}
test_argument_count() {
    ix_reset
    assert_rc 2 'data.array.set ix_A 0' "no VALUE"
    assert_rc 2 'data.array.set ix_A 0 x y' "extra"
    assert_eq "a|b|c|d|e|f|g|h|i|j|" "$(contents ix_A)" "unchanged"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a x y z
    assert_perf 100 500 'data.array.set a 1 NEW'
}
