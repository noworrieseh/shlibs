# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.wrap

test_fills_lines() {
    str.wrap "the quick brown fox jumps over the lazy dog" 10 v
    assert_eq "the quick
brown fox
jumps over
the lazy
dog" "$v"
}
test_white_space_is_collapsed() { str.wrap "  a
	b   c  " 80 v; assert_eq "a b c" "$v"; }
test_long_words_get_their_own_line() { str.wrap "a verylongword b" 4 v; assert_eq "a
verylongword
b" "$v"; }
test_exact_fit() { str.wrap "ab cd" 5 v; assert_eq "ab cd" "$v"; str.wrap "ab cd" 4 v; assert_eq "ab
cd" "$v"; }
test_empty() { assert_out "" "str.wrap '' 10"; assert_out "" "str.wrap '   ' 10"; }
test_glob_characters_are_kept() { str.wrap "* ? [a]" 3 v; assert_eq "* ?
[a]" "$v"; }
test_bad_arguments() { assert_rc 2 "str.wrap a"; assert_rc 2 "str.wrap a 0"; assert_rc 2 "str.wrap a x"; assert_rc 2 "str.wrap a 5 'bad name'"; }

test_utf8_width_is_in_characters() {
    LC_ALL=en_US.UTF-8
    str.wrap 'aaé bbé ccé' 7 a; str.wrap '日本 語テ キスト ab' 5 b
    str.wrap "é$(printf '\302\240')ü" 1 c
    unset LC_ALL
    assert_eq "aaé bbé|ccé" "$(printf '%s' "$a" | tr '\n' '|')"
    assert_eq "日本 語テ|キスト|ab" "$(printf '%s' "$b" | tr '\n' '|')"
    assert_eq "é|ü" "$(printf '%s' "$c" | tr '\n' '|')" "a no-break space separates words"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 180 us; grows with the input
    assert_perf 1000 200 'str.wrap "the quick brown fox jumps over the lazy dog" 12 v'
}
