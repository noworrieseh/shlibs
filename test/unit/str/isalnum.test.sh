# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.isalnum

test_letters_and_digits() { assert_ok "str.isalnum abc123XYZ"; assert_ok "str.isalnum 7"; }
test_not() { for s in '' a-1 'a 1' a_1; do assert_fails "str.isalnum '$s'" "[$s]"; done; }
test_wrong_number_of_arguments() { assert_rc 2 "str.isalnum"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "str.isalnum abc123"; }
