# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map

# ---- plain: the value of each element, one per line ----------------------------------------------------

test_plain() {
    data.array.global T apple banana cherry
    data.array.print T R
    assert_eq "$(printf 'apple\nbanana\ncherry')" "$R"
}

test_plain_printed() {
    data.array.global T a b
    data.array.print T R
    assert_eq "$R" "$(data.array.print T)"
    assert_eq "$(printf 'a\nb\nx')" "$(data.array.print T; echo x)" "printed with one final newline"
}

test_plain_single_and_empty_element() {
    data.array.global O only
    data.array.print O R
    assert_eq only "$R"
    data.array.global S a '' b
    data.array.print S R
    assert_eq "$(printf 'a\n\nb')" "$R" "an empty element is an empty line"
}

# an empty array is no text: nothing printed, OUTVAR emptied
test_plain_empty_array() {
    data.array.global E
    R=stale
    data.array.print E R
    assert_eq '' "$R"
    assert_eq '' "$(data.array.print E)" "nothing printed"
}

test_plain_special_text() {
    data.array.global S '$(echo no) * "q"' 'a b' "it's" 'one
two'
    data.array.print S R
    assert_eq "$(printf '$(echo no) * "q"\na b\nit'"'"'s\none\ntwo')" "$R"
}

test_plain_wide_array() {
    data.array.global W a b c d e f g h i j k
    data.array.print W R
    assert_eq "$(printf 'a\nb\nc\nd\ne\nf\ng\nh\ni\nj\nk')" "$R"
}

# ---- --pretty: the name and each element with its index ------------------------------------------------

test_pretty_layout() {
    data.array.global T apple banana cherry
    data.array.print --pretty T R
    assert_eq "$(printf 'T = [\n    0 = apple\n    1 = banana\n    2 = cherry\n]')" "$R"
}

test_pretty_printed() {
    data.array.global T a b
    data.array.print --pretty T R
    assert_eq "$R" "$(data.array.print --pretty T)"
}

test_pretty_empty_array() {
    data.array.global E
    data.array.print --pretty E R
    assert_eq 'E = []' "$R"
}

test_pretty_empty_and_single_element() {
    data.array.global S ''
    data.array.print --pretty S R
    assert_eq "$(printf 'S = [\n    0 = \n]')" "$R"
    data.array.global O only
    data.array.print --pretty O R
    assert_eq "$(printf 'O = [\n    0 = only\n]')" "$R"
}

# indexes are right-aligned to the width of the last one
test_pretty_indexes_line_up() {
    data.array.global W a b c d e f g h i j k
    data.array.print --pretty W R
    assert_eq '     0 = a' "$(printf '%s\n' "$R" | sed -n 2p)" "first"
    assert_eq '     9 = j' "$(printf '%s\n' "$R" | sed -n 11p)" "ninth"
    assert_eq '    10 = k' "$(printf '%s\n' "$R" | sed -n 12p)" "tenth"
    assert_eq ']' "$(printf '%s\n' "$R" | sed -n '$p')" "footer"
}

test_pretty_multiline_element() {
    data.array.global M 'one
two' x
    data.array.print --pretty M R
    assert_eq "$(printf 'M = [\n    0 = one\n        two\n    1 = x\n]')" "$R"
}

# the continuation indent follows the width of the indexes (11 elements: two digits)
test_pretty_multiline_element_with_wide_indexes() {
    data.array.global M 'one
two' b c d e f g h i j k
    data.array.print --pretty M R
    assert_eq "$(printf '     0 = one\n         two')" "$(printf '%s\n' "$R" | sed -n 2,3p)"
}

test_pretty_special_text() {
    data.array.global S '$(echo no) * "q"' 'a b' "it's"
    data.array.print --pretty S R
    assert_eq "$(printf 'S = [\n    0 = $(echo no) * "q"\n    1 = a b\n    2 = it'"'"'s\n]')" "$R"
}

# ---- both forms ----------------------------------------------------------------------------------------

test_local_array() {
    _f() { data.array.local L; data.array.append L x y; data.array.print L R; data.array.print --pretty L P; }
    _f
    assert_eq "$(printf 'x\ny')" "$R"
    assert_eq "$(printf 'L = [\n    0 = x\n    1 = y\n]')" "$P"
}

test_array_is_left_alone() {
    data.array.global T a b
    data.array.print T R
    data.array.print --pretty T R
    data.array.length T n
    assert_eq 2 "$n"
    data.array.get T 1 v
    assert_eq b "$v"
}

# --pretty is an option only as the first argument
test_pretty_only_first() {
    data.array.global T a
    assert_rc 2 'data.array.print T --pretty' "an output variable named --pretty"
    assert_rc 2 'data.array.print --pretty'
    assert_rc 2 'data.array.print --pretty --pretty T'
}

test_not_an_array() {
    data.array.global T a
    S=hello
    data.map.global PM
    local pretty
    for pretty in '' --pretty; do
        assert_rc 2 "data.array.print $pretty S"
        assert_rc 2 "data.array.print $pretty NoSuchArray R"
        assert_rc 2 "data.array.print $pretty T 'bad name'"
        assert_rc 2 "data.array.print $pretty"
        assert_rc 2 "data.array.print $pretty T R extra"
        assert_rc 2 "data.array.print $pretty PM" "map"
    done
}

test_perf() {
    data.array.global P apple banana cherry
    case $TEST_SHELL in
        bash3|dash) _budget=2500 ;;
        *) _budget=1000 ;;
    esac
    assert_perf "$_budget" 100 'data.array.print P R'
}

test_perf_pretty() {
    data.array.global P apple banana cherry
    case $TEST_SHELL in
        bash3|dash) _budget=2500 ;;
        *) _budget=1000 ;;
    esac
    assert_perf "$_budget" 100 'data.array.print --pretty P R'
}
