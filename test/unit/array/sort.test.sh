# import: array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_sorts_in_byte_order() {
    array.declare a banana Apple cherry apple Banana
    array.sort a
    assert_eq "Apple|Banana|apple|banana|cherry|" "$(contents a)"
}

test_numbers_are_text_not_numeric() {
    array.declare a 9 10 100 2
    array.sort a
    assert_eq "10|100|2|9|" "$(contents a)"
}

test_punctuation_sorts_before_letters() {
    array.declare a '<x>' run -h --help '<args>' a-b 'a b'
    array.sort a
    assert_eq "--help|-h|<args>|<x>|a b|a-b|run|" "$(contents a)"
}

test_empty_and_single_element_arrays() {
    array.declare a
    array.sort a
    assert_eq "" "$(contents a)"
    array.declare b only
    array.sort b
    assert_eq "only|" "$(contents b)"
}

test_duplicates_and_empty_strings_are_kept() {
    array.declare a b '' a b '' a
    array.sort a
    assert_eq "||a|a|b|b|" "$(contents a)"
}

test_an_array_of_only_empty_strings() {
    array.declare a '' '' ''
    array.sort a
    assert_eq "|||" "$(contents a)"
}

test_elements_with_spaces_and_globs() {
    array.declare a 'b c' '*' '?' 'a  b'
    array.sort a
    assert_eq "*|?|a  b|b c|" "$(contents a)"
}

test_order_does_not_depend_on_the_locale() {
    LC_ALL=en_US.UTF-8
    array.declare a b A a B
    array.sort a
    assert_eq "A|B|a|b|" "$(contents a)"
    assert_eq "en_US.UTF-8" "$LC_ALL" "caller's LC_ALL must be restored"
}

test_other_arrays_are_untouched() {
    array.declare a c b a; array.declare other z y x
    array.sort a
    assert_eq "z|y|x|" "$(contents other)"
}

test_bad_array_name_is_rejected() {
    assert_rc 2 "array.sort 'bad name'"
    assert_rc 2 "array.sort ''"
    assert_rc 2 "array.sort 1abc"
}

test_works_under_shlibs_compat() {
    f() { array.declare k c a b '<x>'; array.sort k; contents k; }
    assert_out "<x>|a|b|c|" 'shlibs.compat f'
}

test_sorts_every_element_of_a_longer_list() {
    array.declare a m d x a q c z b y e
    array.sort a
    assert_eq "a|b|c|d|e|m|q|x|y|z|" "$(contents a)"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    i=0; while [ "$i" -lt 50 ]; do array.push a "e$((i * 7 % 37))"; i=$((i + 1)); done
    assert_perf 5000 20 'array.sort a' 'sort 50'
}
