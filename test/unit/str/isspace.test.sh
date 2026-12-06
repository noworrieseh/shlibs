# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.isspace

test_white_space() { assert_ok "str.isspace ' '"; assert_ok "str.isspace \"\$(printf ' \\t\\r\\f\\v')\""; assert_ok "str.isspace '
'"; }
test_not() { assert_fails "str.isspace ''"; assert_fails "str.isspace ' a '"; }
test_wrong_number_of_arguments() { assert_rc 2 "str.isspace"; }

test_utf8_unicode_white_space() {
    LC_ALL=en_US.UTF-8
    str.isspace "$(printf '\302\240\343\200\200 \342\200\203')"; a=$?
    str.isspace "$(printf '\302\240é')"; b=$?
    unset LC_ALL
    assert_eq "0 1" "$a $b"
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "str.isspace '   '"; }
