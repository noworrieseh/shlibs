# import: array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_removes_repeats_keeping_the_first() {
    array.declare a b a b c a d
    array.rmdups a
    assert_eq "b|a|c|d|" "$(contents a)"
}

test_no_duplicates_is_unchanged() {
    array.declare a x y z
    array.rmdups a
    assert_eq "x|y|z|" "$(contents a)"
}

test_empty_array() {
    array.declare a
    array.rmdups a
    assert_eq "" "$(contents a)"
}

test_empty_strings_are_ordinary_elements() {
    array.declare a '' x '' y
    array.rmdups a
    assert_eq "|x|y|" "$(contents a)"
}

test_elements_that_look_like_patterns_are_compared_literally() {
    array.declare a '*' a '?' '*' '[ab]' a
    array.rmdups a
    assert_eq "*|a|?|[ab]|" "$(contents a)"
}

test_spaces_matter() {
    array.declare a 'a b' 'a  b' 'a b'
    array.rmdups a
    assert_eq "a b|a  b|" "$(contents a)"
}

test_bad_name_is_rejected() {
    assert_rc 2 "array.rmdups 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { array.declare a x y x; array.rmdups a; array.length a n; echo "$n"; }
    assert_out 2 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

# Quadratic in the array length today.
test_perf() {
    i=0; while [ "$i" -lt 50 ]; do array.push a "e$((i * 7 % 37))"; i=$((i + 1)); done
    assert_perf 25000 10 'array.rmdups a' 'rmdups 50'
}
