# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.words
# import: data.array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_splits_on_spaces() {
    data.array.global w
    str.words "a b  c" w
    assert_eq "a|b|c|" "$(contents w)"
}

test_splits_on_tabs_and_newlines() {
    data.array.global w
    str.words "$(printf 'a\tb\nc')" w
    assert_eq "a|b|c|" "$(contents w)"
}

test_leading_and_trailing_whitespace_is_ignored() {
    data.array.global w
    str.words "   a b   " w
    assert_eq "a|b|" "$(contents w)"
}

test_a_first_word_starting_with_dashes_is_kept() {
    data.array.global w
    str.words "--dry-run run" w
    assert_eq "--dry-run|run|" "$(contents w)"
}

test_empty_string_gives_an_empty_array() {
    data.array.declare w stale
    str.words "" w
    data.array.length w n
    assert_eq 0 "$n"
}

test_glob_characters_are_not_expanded() {
    data.array.global w
    : > file1; : > file2
    str.words "* ?" w
    assert_eq "*|?|" "$(contents w)"
}

test_the_result_is_an_array_array() {
    data.array.global w
    str.words "x y z" w
    data.array.get w 2 v
    assert_eq z "$v"
    data.array.append w extra
    assert_eq "x|y|z|extra|" "$(contents w)"
}

test_bad_array_name_is_rejected() {
    assert_rc 2 "str.words 'a b' 'bad name'"
    assert_rc 2 "str.words 'a b' ''"
}

test_works_under_shlibs_compat() {
    data.array.global w
    f() { str.words "x y z" w; data.array.get w 0 a; data.array.get w 2 b; echo "$a$b"; }
    assert_out "xz" 'shlibs.compat f'
}

test_the_callers_ifs_does_not_matter() {
    data.array.global w
    IFS=,
    str.words 'a b,c' w
    unset IFS
    assert_eq "a|b,c|" "$(contents w)"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global w
    case $TEST_SHELL in
        bash3) _budget=1000 ;;   # about 180 us on macOS, against 6 to 12 us in bash 5 and zsh
        sh) _budget=500 ;;      # portable default (data.array.* array): about 70 us on macOS
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 200 "str.words 'a b  c' w"
}
