# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.ord

test_ascii() { assert_out 65 "str.ord A"; assert_out 97 "str.ord abc"; assert_out 32 "str.ord ' '"; assert_out 10 "str.ord '
'"; }
test_quotes_and_specials() { assert_out 39 "str.ord \"'\""; assert_out 34 "str.ord '\"'"; assert_out 42 "str.ord '*'"; }
test_first_byte_of_utf8() { str.ord é v; assert_eq 195 "$v"; LC_ALL=en_US.UTF-8; str.ord € v; unset LC_ALL; assert_eq 226 "$v"; }
test_high_bytes_are_not_negative() { str.ord "$(printf '\377')" v; assert_eq 255 "$v"; }
test_the_callers_locale_is_restored() { LC_ALL=en_US.UTF-8; str.ord a v; assert_eq en_US.UTF-8 "$LC_ALL"; unset LC_ALL; }
test_bad_arguments() { assert_rc 2 "str.ord ''"; assert_rc 2 "str.ord a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=1000 ;;   # the shell-code shlibs.printf (bash 3.2's own gives negative bytes): about 240 us
        *) _budget=250 ;;           # about 50 us
    esac
    assert_perf "$_budget" 500 "str.ord A v"
}
