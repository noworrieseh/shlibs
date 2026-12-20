# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map

test_equal() {
    data.array.global A 1 2 3
    data.array.global B 1 2 3
    assert_ok "data.array.eq A B"
}

test_empty_arrays_are_equal() {
    data.array.global A
    data.array.global B
    assert_ok "data.array.eq A B"
}

test_different_elements() {
    data.array.global A 1 2 3
    data.array.global B 1 2 4
    assert_fails "data.array.eq A B"
}

test_different_lengths() {
    data.array.global A 1 2 3
    data.array.global B 1 2
    data.array.global C 1 2 3 4
    assert_fails "data.array.eq A B"
    assert_fails "data.array.eq A C"
}

test_same_array() {
    data.array.global A a b c
    assert_ok "data.array.eq A A"
}

test_hostile_elements() {
    data.array.global A '$HOME' '$(echo bad)' '`echo bad`' "it's" 'say "hi"' 'back\slash' '*' '?' '[a]' '' "x
y"
    data.array.global B '$HOME' '$(echo bad)' '`echo bad`' "it's" 'say "hi"' 'back\slash' '*' '?' '[a]' '' "x
y"
    data.array.global C '$HOME' '$(echo bad)' '`echo bad`' "it's" 'say "hi"' 'back\slash' '*' '?' '[a]' '' "x
z"
    assert_ok "data.array.eq A B"
    assert_fails "data.array.eq A C"
}

test_not_an_array_is_status_2() {
    data.array.global A 1
    s=scalar
    data.map.global M
    data.map.set M k v
    assert_rc 2 "data.array.eq s A"
    assert_rc 2 "data.array.eq A s"
    assert_rc 2 "data.array.eq M A"
    assert_rc 2 "data.array.eq A nope"
    assert_eq scalar "$s"
    data.map.get M k v
    assert_eq v "$v"
}

test_bad_arguments() {
    data.array.global A 1
    assert_rc 2 "data.array.eq A"
    assert_rc 2 "data.array.eq A B C"
    assert_rc 2 "data.array.eq 'bad name' A"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global A 1 2 3 4 5 6 7 8
    data.array.global B 1 2 3 4 5 6 7 8
    case $TEST_SHELL in
        dash|bash3) _budget=5000 ;;   # portable get/length path is slower
        *) _budget=2500 ;;
    esac
    assert_perf "$_budget" 200 "data.array.eq A B"
}
