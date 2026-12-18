# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map

setup() {
    data.map.global T
    data.map.set T name Andrew
    data.map.set T color blue
}

# the key lines, sorted, so that the map's own order (which differs per shell) does not matter
_body() { printf '%s\n' "$1" | sed '1d;$d' | LC_ALL=C sort; }

test_layout() {
    data.map.print T R
    assert_eq 'T = {' "$(printf '%s\n' "$R" | sed -n 1p)" "header"
    assert_eq '}' "$(printf '%s\n' "$R" | sed -n '$p')" "footer"
    assert_eq "$(printf '    color = blue\n    name = Andrew')" "$(_body "$R")"
}

test_printed() {
    data.map.print T R
    assert_eq "$R" "$(data.map.print T)"
}

test_emulated_order_is_insertion_order() {
    skip_on "bash zsh ksh" "native arrays keep their own order (hash order; sorted in ksh93)" && return 0
    data.map.print T R
    assert_eq "$(printf 'T = {\n    name = Andrew\n    color = blue\n}')" "$R"
}

test_empty_map() {
    data.map.global E
    data.map.print E R
    assert_eq 'E = {}' "$R"
}

test_multiline_value() {
    data.map.global M
    data.map.set M k 'one
two'
    data.map.print M R
    assert_eq "$(printf 'M = {\n    k = one\n        two\n}')" "$R"
}

test_special_text() {
    data.map.global S
    data.map.set S 'a b' '$(echo no) * "q"'
    data.map.print S R
    assert_eq "$(printf 'S = {\n    a b = $(echo no) * "q"\n}')" "$R"
}

test_not_a_map() {
    S=hello
    assert_rc 2 'data.map.print S'
    assert_rc 2 'data.map.print NoSuchMap R'
    assert_rc 2 "data.map.print T 'bad name'"
    assert_rc 2 'data.map.print'
}

test_local_map() {
    _f() { data.map.local L; data.map.set L k v; data.map.print L R; }
    _f
    assert_eq "$(printf 'L = {\n    k = v\n}')" "$R"
}

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=2500 ;;
        *) _budget=1000 ;;
    esac
    assert_perf "$_budget" 100 'data.map.print T R'
}

# continuation lines line up under the value: the key is measured in characters (UTF-8 too)
test_multiline_value_utf8_key() {
    data.map.global M
    LC_ALL=en_US.UTF-8
    data.map.set M 'clé€' 'one
two'
    data.map.print M R
    unset LC_ALL
    assert_eq "$(printf 'M = {\n    clé€ = one\n           two\n}')" "$R"
}
