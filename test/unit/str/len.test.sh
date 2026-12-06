# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.len

test_length() { assert_out 5 "str.len hello"; assert_out 0 "str.len ''"; }
test_white_space_and_newlines_count() { str.len " a
b " v; assert_eq 5 "$v"; }
test_output_variable() { str.len hello v; assert_eq 5 "$v"; }
test_characters_in_a_utf8_locale() {
    LC_ALL=en_US.UTF-8; str.len 'é€' v; unset LC_ALL
    assert_eq 2 "$v"
}
# lib/str counts characters of UTF-8 text in every shell: bash and zsh in a UTF-8 locale (LANG serves
# when LC_ALL and LC_CTYPE are unset), dash always (str/_utf8).
test_utf8_lengths() {
    LC_ALL=en_US.UTF-8
    str.len "$(printf 'h\303\251llo')" a; str.len "$(printf '\360\237\230\200x')" b
    str.len "$(printf 'a\tb\nc')" c; str.len '' d
    unset LC_ALL
    assert_eq "5 2 5 0" "$a $b $c $d"
}
test_lang_names_the_locale() {
    ( unset LC_ALL LC_CTYPE; LANG=en_US.UTF-8; str.len 'é€' v; echo "$v" ) > out
    assert_eq 2 "$(cat out)"
}
test_bad_output_variable_name() { assert_rc 2 "str.len a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 15 us
    assert_perf 100 500 "str.len hello v"
}
