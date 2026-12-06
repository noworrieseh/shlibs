# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str._case

test_lower_ascii() { __str_case lower 'HeLLo WORLD-Z'; assert_eq 'hello world-z' "$__str_case_r"; }
test_upper_ascii() { __str_case upper 'HeLLo world-a'; assert_eq 'HELLO WORLD-A' "$__str_case_r"; }
test_nothing_to_change() { __str_case lower 'abc 123'; assert_eq 'abc 123' "$__str_case_r"; }
test_empty() { __str_case upper ''; assert_eq '' "$__str_case_r"; }
test_every_letter() {
    __str_case lower ABCDEFGHIJKLMNOPQRSTUVWXYZ; assert_eq abcdefghijklmnopqrstuvwxyz "$__str_case_r"
    __str_case upper abcdefghijklmnopqrstuvwxyz; assert_eq ABCDEFGHIJKLMNOPQRSTUVWXYZ "$__str_case_r"
}
test_pattern_characters_are_literal() {
    __str_case upper 'a*b?[c]!^\-'; assert_eq 'A*B?[C]!^\-' "$__str_case_r"
}
test_newlines_kept() {
    __str_case upper "a

"; assert_eq "A

" "$__str_case_r"
}
test_non_ascii_refused() { assert_rc 1 "__str_case lower 'École'"; }
test_control_character_refused() { assert_rc 1 "__str_case lower \"\$(printf 'A\\001')\""; }

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 200 "__str_case lower 'Content-Type'"
}
