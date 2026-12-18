# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.lower

test_lowercases() { assert_out "hello world" "str.lower 'HeLLo WORLD'"; }
test_already_lower() { assert_out "abc" "str.lower abc"; }
test_empty() { assert_out "" "str.lower ''"; }
test_digits_and_punctuation_unchanged() { assert_out "a1-b_2" "str.lower 'A1-B_2'"; }

test_output_variable() { str.lower 'HeLLo' v; assert_eq hello "$v"; }
test_output_variable_keeps_trailing_newlines() {
    str.lower "$(printf 'A\n\nB')
" v
    assert_eq "$(printf 'a\n\nb')
" "$v"
}
test_bad_output_variable_name() { assert_rc 2 "str.lower A 'bad name'"; }

test_bracket_and_glob_characters_unchanged() { assert_out 'a]!^\-[z]*?' "str.lower 'A]!^\\-[Z]*?'"; }
test_tab_and_quotes() { str.lower "Q	\"'\`" v; assert_eq "q	\"'\`" "$v"; }
# Non-ASCII text goes through tr (sh, bash 3.2) or the shell: the ASCII letters still convert,
# whatever the locale does with the others.
test_non_ascii_text_still_converts_ascii() { str.lower 'É-AB' v; assert_contains "$v" '-ab'; }

test_utf8_letters() {
    LC_ALL=en_US.UTF-8
    str.lower 'ÑANDÚ É' a; str.lower 'ABC' b
    unset LC_ALL
    assert_eq "ñandú é abc" "$a $b"
}

# ---- performance ------------------------------------------------------------

# bash3 and sh have no ${x,,}: the portable default converts ASCII in shell code
# (str._case, a loop per letter to change), no process.
test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=500 ;;
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 200 "str.lower 'HeLLo WORLD' v"
}

# Text that is not ASCII still costs the tr process in the default.
test_perf_non_ascii() {
    case $TEST_SHELL in
        bash3|dash) _budget=5000 ;;
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 50 "str.lower 'ÉCOLE' v"
}
