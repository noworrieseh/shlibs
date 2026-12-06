# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_sorts_in_byte_order() {
    data.array.declare a banana Apple cherry apple Banana
    data.array.sort a
    assert_eq "Apple|Banana|apple|banana|cherry|" "$(contents a)"
}

test_numbers_are_text_not_numeric() {
    data.array.declare a 9 10 100 2
    data.array.sort a
    assert_eq "10|100|2|9|" "$(contents a)"
}

test_punctuation_sorts_before_letters() {
    data.array.declare a '<x>' run -h --help '<args>' a-b 'a b'
    data.array.sort a
    assert_eq "--help|-h|<args>|<x>|a b|a-b|run|" "$(contents a)"
}

test_empty_and_single_element_arrays() {
    data.array.declare a
    data.array.sort a
    assert_eq "" "$(contents a)"
    data.array.declare b only
    data.array.sort b
    assert_eq "only|" "$(contents b)"
}

test_duplicates_and_empty_strings_are_kept() {
    data.array.declare a b '' a b '' a
    data.array.sort a
    assert_eq "||a|a|b|b|" "$(contents a)"
}

test_an_array_of_only_empty_strings() {
    data.array.declare a '' '' ''
    data.array.sort a
    assert_eq "|||" "$(contents a)"
}

test_elements_with_spaces_and_globs() {
    data.array.declare a 'b c' '*' '?' 'a  b'
    data.array.sort a
    assert_eq "*|?|a  b|b c|" "$(contents a)"
}

test_order_does_not_depend_on_the_locale() {
    LC_ALL=en_US.UTF-8
    data.array.declare a b A a B
    data.array.sort a
    assert_eq "A|B|a|b|" "$(contents a)"
    assert_eq "en_US.UTF-8" "$LC_ALL" "caller's LC_ALL must be restored"
}

test_other_arrays_are_untouched() {
    data.array.declare a c b a; data.array.declare other z y x
    data.array.sort a
    assert_eq "z|y|x|" "$(contents other)"
}

test_bad_array_name_is_rejected() {
    assert_rc 2 "data.array.sort 'bad name'"
    assert_rc 2 "data.array.sort ''"
    assert_rc 2 "data.array.sort 1abc"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare k c a b '<x>'; data.array.sort k; contents k; }
    assert_out "<x>|a|b|c|" 'shlibs.compat f'
}

test_sorts_every_element_of_a_longer_list() {
    data.array.declare a m d x a q c z b y e
    data.array.sort a
    assert_eq "a|b|c|d|e|m|q|x|y|z|" "$(contents a)"
}

# a name that is not an array (a scalar, a map, nothing) is refused with status 2 and left alone, as in
# every shell; data.map.* refuses a non-map the same way
test_not_an_array_is_status_2() {
    data.array.isarray naa_src || data.array.global naa_src 1
    naa_s=keep; data.map.ismap naa_m || data.map.global naa_m; data.map.set naa_m 0 zero
    assert_rc 2 'data.array.sort naa_s' "scalar"
    assert_eq keep "$naa_s" "scalar unchanged"
    assert_rc 2 'data.array.sort naa_m' "map"
    data.map.get naa_m 0 naa_v; assert_eq zero "$naa_v" "map unchanged"
    assert_rc 2 'data.array.sort naa_unset' "unset"
}

test_argument_count() {
    data.array.global ac_A
    data.array.fill ac_A a b
    assert_rc 2 'data.array.sort' "too few"
    assert_rc 2 'data.array.sort ac_A x' "too many"
    assert_eq "a|b|" "$(contents ac_A)" "unchanged"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    i=0; while [ "$i" -lt 50 ]; do data.array.append a "e$((i * 7 % 37))"; i=$((i + 1)); done
    assert_perf 5000 20 'data.array.sort a' 'sort 50'
}
