# import: str.words
# import: shlibs.compat

test_splits_on_spaces() {
    str.words "a b  c" w
    assert_eq 3 "${#w[@]}" "count"
    assert_eq "a|b|c|" "$(printf '%s|' "${w[@]}")"
}

test_splits_on_tabs_and_newlines() {
    str.words "$(printf 'a\tb\nc')" w
    assert_eq "a|b|c|" "$(printf '%s|' "${w[@]}")"
}

test_leading_and_trailing_whitespace_is_ignored() {
    str.words "   a b   " w
    assert_eq "a|b|" "$(printf '%s|' "${w[@]}")"
}

test_a_first_word_starting_with_dashes_is_kept() {
    str.words "--dry-run run" w
    assert_eq "--dry-run|run|" "$(printf '%s|' "${w[@]}")"
}

test_empty_string_gives_an_empty_array() {
    w=(stale)
    str.words "" w
    assert_eq 0 "${#w[@]}"
}

test_glob_characters_are_not_expanded() {
    : > file1; : > file2
    str.words "* ?" w
    assert_eq "*|?|" "$(printf '%s|' "${w[@]}")"
}

test_assigns_the_callers_local_array() {
    f() { local -a w; str.words "x y" w; printf '%s|' "${w[@]}"; }
    assert_out "x|y|" 'f'
    assert_empty "${w[*]-}" "global w must not be set"
}

test_bad_array_name_is_rejected() {
    assert_rc 2 "str.words 'a b' 'bad name'"
    assert_rc 2 "str.words 'a b' ''"
}

test_works_under_shlibs_compat() {
    f() { local -a w; str.words "x y z" w; echo "${w[0]}${w[2]}"; }
    assert_out "xz" 'shlibs.compat f'
}
