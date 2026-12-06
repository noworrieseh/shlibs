# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.lpad

test_pads_on_the_left() { assert_out "   ab" "str.lpad ab 5 ' '"; assert_out "00042" "str.lpad 42 5 0"; }
test_empty_char_is_a_space() { str.lpad ab 4 '' v; assert_eq "  ab" "$v"; }
test_long_strings_are_unchanged() { assert_out "abcdef" "str.lpad abcdef 3 ' '"; assert_out "abc" "str.lpad abc 3 x"; }
test_bad_arguments() { assert_rc 2 "str.lpad a 3"; assert_rc 2 "str.lpad a x ' '"; assert_rc 2 "str.lpad a 3 ab"; assert_rc 2 "str.lpad a 3 x 'bad name'"; }

test_utf8_width_and_fill_are_characters() {
    LC_ALL=en_US.UTF-8
    str.lpad 'é€' 5 '.' a; str.lpad '' 3 'é' b
    run "str.lpad a 3 'éé'"
    unset LC_ALL
    assert_eq "...é€ ééé" "$a $b"
    assert_eq 2 "$RC" "a fill of two characters"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 60 us
    assert_perf 250 500 "str.lpad 42 8 0 v"
}
