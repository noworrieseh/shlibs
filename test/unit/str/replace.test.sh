# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.replace

# rp INITIAL PATTERN REPLACEMENT: V=INITIAL, then str.replace V ...; RC is its status
rp() { V=$1; str.replace V "$2" "$3"; RC=$?; }

test_replaces_the_first_match_only() { rp a-b-c - +; assert_eq 0 "$RC"; assert_eq a+b-c "$V"; }
test_glob_takes_the_longest_match_at_the_leftmost_position() {
    rp abc123def456 '[0-9]*' X;  assert_eq abcX "$V" "[0-9]* runs to the end"
    rp abc123def456 '[0-9]' X;   assert_eq abcX23def456 "$V" "one character"
    rp 'x.tar.gz' '.*' '';       assert_eq x "$V" "suffix"
    rp aaa 'a*' X;               assert_eq X "$V" "whole string"
    rp 'one two' '?' X;          assert_eq 'Xne two' "$V" "?"
    rp some-long-string-with-dashes '-*-' +; assert_eq some+dashes "$V" "-*- from the first dash to the last"
}
test_no_match_leaves_the_variable_and_returns_1() {
    rp abc z X;   assert_eq 1 "$RC"; assert_eq abc "$V"
    rp '' a X;    assert_eq 1 "$RC"; assert_eq '' "$V" "empty value"
}
test_empty_pattern_never_matches() { rp abc '' X; assert_eq 1 "$RC"; assert_eq abc "$V"; }
test_star_matches_an_empty_value() { rp '' '*' X; assert_eq 0 "$RC"; assert_eq X "$V"; }
test_replacement_is_literal() {
    rp abc b '&';       assert_eq 'a&c' "$V" "& is not the match"
    rp abc b '[&]';     assert_eq 'a[&]c' "$V" "[&]"
    rp abc b '\1\';     assert_eq 'a\1\c' "$V" "backslashes"
    rp abc b '*?';      assert_eq 'a*?c' "$V" "glob characters"
    rp abc b '"q"';     assert_eq 'a"q"c' "$V" "quotes"
    rp abc b '$HOME';   assert_eq 'a$HOMEc' "$V" "no expansion"
    rp abc b '';        assert_eq 'ac' "$V" "empty"
}
test_replacement_is_not_searched_again() { rp aXb X XX; assert_eq aXXb "$V"; }
test_hash_and_percent_are_literal_in_the_pattern() {
    rp 'a#b%c' '#b' X;  assert_eq 0 "$RC"; assert_eq 'aX%c' "$V" "#b is not anchored"
    rp 'a#b%c' '%c' X;  assert_eq 'a#bX' "$V" "%c is not anchored"
    rp 'ab' '#a' X;     assert_eq 1 "$RC"; assert_eq ab "$V" "#a does not mean a at the start"
}
test_quoted_pattern_characters_are_literal() {
    rp 'a*b' '\*' X;    assert_eq aXb "$V" "backslash"
    rp 'a[1]b' '\[1\]' X; assert_eq aXb "$V" "brackets"
}
test_white_space_and_newlines_are_kept() {
    rp '  a  b  ' a X;  assert_eq '  X  b  ' "$V"
    V=$(printf 'line1\nline2'); str.replace V 1 one
    assert_eq "$(printf 'lineone\nline2')" "$V" "newline"
}
test_bad_variable_name() {
    assert_rc 2 'str.replace 1bad a b'
    assert_rc 2 'str.replace "a b" a b'
    assert_rc 2 "str.replace 'x;y' a b"
}
test_wrong_number_of_arguments() {
    assert_rc 2 'str.replace V a'
    assert_rc 2 'str.replace V a b c'
}
# any name works but the reserved __str_* ones (the functions' own locals): short names that a
# careless implementation would use for its own temporaries included
test_any_variable_name_works() {
    for _n in s pre out r v; do
        eval "$_n=hello"; str.replace "$_n" l L
        eval "_v=\$$_n"; assert_eq heLlo "$_v" "$_n"
    done
}

test_utf8_question_mark_is_one_character() {
    LC_ALL=en_US.UTF-8
    v='héllo'; str.replace v 'é?' 'ÆØ'; a=$v
    v='日本語'; str.replace v '?語' 'x'; b=$v
    unset LC_ALL
    assert_eq "hÆØlo 日x" "$a $b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 30 us (the name check, an eval and the assignment)
    assert_perf 250 500 'V=some-long-string-with-dashes; str.replace V "-*-" +'
}
