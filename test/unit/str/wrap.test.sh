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

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 180 us; grows with the input
    assert_perf 1000 200 'str.wrap "the quick brown fox jumps over the lazy dog" 12 v'
}
