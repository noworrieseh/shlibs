# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

setup() { data.array.declare A a b c d e f; }

test_start_and_length() { data.array.global B; data.array.slice A 1 3 B; assert_eq "b|c|d|" "$(contents B)"; }
test_empty_length_runs_to_the_end() { data.array.global B; data.array.slice A 4 '' B; assert_eq "e|f|" "$(contents B)"; }
test_negative_start() { data.array.global B; data.array.slice A -2 '' B; assert_eq "e|f|" "$(contents B)"; data.array.slice A -3 1 B; assert_eq "d|" "$(contents B)"; }
test_negative_length() { data.array.global B; data.array.slice A 1 -2 B; assert_eq "b|c|d|" "$(contents B)"; data.array.slice A 4 -3 B; assert_eq "" "$(contents B)"; }
test_out_of_range_is_clamped() {
    data.array.global B
    data.array.slice A 10 2 B; assert_eq "" "$(contents B)"
    data.array.slice A -10 2 B; assert_eq "a|b|" "$(contents B)"
    data.array.slice A 5 100 B; assert_eq "f|" "$(contents B)"
}
test_replaces_the_destination() { data.array.declare B x y z w v u t; data.array.slice A 0 1 B; assert_eq "a|" "$(contents B)"; }
test_destination_may_be_the_source() { data.array.slice A 2 2 A; assert_eq "c|d|" "$(contents A)"; }
test_elements_keep_any_text() { data.array.global T; data.array.declare S 'a b' '*' '' '$(x)'; data.array.slice S 0 '' T; assert_eq "a b|*||\$(x)|" "$(contents T)"; }
test_absent_source_is_status_2() { assert_rc 2 "data.array.slice NOPE 0 '' B"; }
test_bad_arguments() {
    assert_rc 2 "data.array.slice A 0 1"
    assert_rc 2 "data.array.slice A x 1 B"
    assert_rc 2 "data.array.slice A 0 1.5 B"
    assert_rc 2 "data.array.slice 'bad name' 0 1 B"
    assert_rc 2 "data.array.slice A 0 1 'bad name'"
}
test_works_under_shlibs_compat() { data.array.global B; f() { data.array.slice A 1 2 B; data.array.get B 1 r; echo "$r"; }; assert_out c 'shlibs.compat f'; }

# a name that is not an array (a scalar, a map, nothing) is refused with status 2 and left alone, as in
# every shell; data.map.* refuses a non-map the same way
test_not_an_array_is_status_2() {
    data.array.isarray naa_src || data.array.global naa_src 1
    naa_s=keep; data.map.ismap naa_m || data.map.global naa_m; data.map.set naa_m 0 zero
    assert_rc 2 'data.array.slice naa_s 0 1 naa_dst' "scalar"
    assert_eq keep "$naa_s" "scalar unchanged"
    assert_rc 2 'data.array.slice naa_m 0 1 naa_dst' "map"
    data.map.get naa_m 0 naa_v; assert_eq zero "$naa_v" "map unchanged"
    assert_rc 2 'data.array.slice naa_unset 0 1 naa_dst' "unset"
}

ix_reset() { data.array.isarray ix_A || data.array.global ix_A; data.array.fill ix_A a b c d e f g h i j; }

test_huge_and_zero_padded_positions() {
    data.array.global ix_B
    ix_reset
    data.array.slice ix_A 08 02 ix_B;                    assert_eq "i|j|" "$(contents ix_B)" "08 02"
    data.array.slice ix_A 0 99999999999999999999 ix_B;   assert_eq "a|b|c|d|e|f|g|h|i|j|" "$(contents ix_B)" "huge LEN"
    data.array.slice ix_A 99999999999999999999 1 ix_B;   assert_eq "" "$(contents ix_B)" "huge START"
    data.array.slice ix_A -99999999999999999999 2 ix_B;  assert_eq "a|b|" "$(contents ix_B)" "-huge START"
    data.array.slice ix_A 0 -99999999999999999999 ix_B;  assert_eq "" "$(contents ix_B)" "-huge LEN"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=1000 ;;     # one eval per element: about 320 us
        bash3) _budget=200 ;;   # about 136 us
        *) _budget=150 ;;       # about 93 us in bash, 74 us in zsh
    esac
    assert_perf "$_budget" 200 "data.array.slice A 1 3 B"
}

# DST must be an array made by data.array.global or data.array.local
test_a_dst_that_is_not_an_array_is_status_2() {
    assert_rc 2 "data.array.slice A 0 1 sl_new" "unset"
    sl_s=keep; assert_rc 2 "data.array.slice A 0 1 sl_s" "scalar"; assert_eq keep "$sl_s"
}
