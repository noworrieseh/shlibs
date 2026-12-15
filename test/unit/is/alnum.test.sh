# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is.alnum

test_letters_and_digits() { assert_ok "is.alnum abc123XYZ"; assert_ok "is.alnum 7"; }
test_not() { for s in '' a-1 'a 1' a_1; do assert_fails "is.alnum '$s'" "[$s]"; done; }
test_wrong_number_of_arguments() { assert_rc 2 "is.alnum"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "is.alnum abc123"; }
