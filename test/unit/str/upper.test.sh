# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.upper

test_uppercases() { assert_out "HELLO WORLD" "str.upper 'HeLLo world'"; }
test_already_upper() { assert_out "ABC" "str.upper ABC"; }
test_empty() { assert_out "" "str.upper ''"; }
test_digits_and_punctuation_unchanged() { assert_out "A1-B_2" "str.upper 'a1-b_2'"; }

test_output_variable() { str.upper 'HeLLo' v; assert_eq HELLO "$v"; }
test_output_variable_keeps_trailing_newlines() { str.upper "a
" v; assert_eq "A
" "$v"; }
test_bad_output_variable_name() { assert_rc 2 "str.upper a 'bad name'"; }

test_bracket_and_glob_characters_unchanged() { assert_out 'A]!^\-[Z]*?' "str.upper 'a]!^\\-[z]*?'"; }
test_tab_and_quotes() { str.upper "Q	\"'\`" v; assert_eq "Q	\"'\`" "$v"; }
# Non-ASCII text goes through tr (sh, bash 3.2) or the shell: the ASCII letters still convert,
# whatever the locale does with the others.
test_non_ascii_text_still_converts_ascii() { str.upper 'é-ab' v; assert_contains "$v" '-AB'; }

test_utf8_letters() {
    LC_ALL=en_US.UTF-8
    str.upper 'ñandú é' a; str.upper 'abc' b
    unset LC_ALL
    assert_eq "ÑANDÚ É ABC" "$a $b"
}

# ---- performance ------------------------------------------------------------

# bash3 and sh have no ${x^^}: the portable default converts ASCII in shell code
# (str._case, a loop per letter to change), no process.
test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=500 ;;
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 200 "str.upper 'HeLLo world' v"
}

# Text that is not ASCII still costs the tr process in the default.
test_perf_non_ascii() {
    case $TEST_SHELL in
        bash3|dash) _budget=5000 ;;
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 50 "str.upper 'école' v"
}
