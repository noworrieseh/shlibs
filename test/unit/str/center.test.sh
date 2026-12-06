# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.center

test_centres() { assert_out "-ab-" "str.center ab 4 -"; assert_out "-ab--" "str.center ab 5 -" "the odd one on the right"; }
test_long_strings_are_unchanged() { assert_out "abc" "str.center abc 2 -"; }
test_bad_arguments() { assert_rc 2 "str.center a 3"; assert_rc 2 "str.center a 3 ab"; }

test_utf8_width_and_fill_are_characters() {
    LC_ALL=en_US.UTF-8
    str.center 'é' 5 '-' a; str.center '日本' 6 '・' b
    unset LC_ALL
    assert_eq "--é-- ・・日本・・" "$a $b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 80 us (two str.repeat calls)
    assert_perf 500 500 "str.center ab 9 - v"
}
