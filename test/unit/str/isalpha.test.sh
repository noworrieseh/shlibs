# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.isalpha

test_letters() { assert_ok "str.isalpha abcXYZ"; }
test_not_letters() { for s in '' a1 'a b' a_b é; do assert_fails "str.isalpha '$s'" "[$s]"; done; }
test_wrong_number_of_arguments() { assert_rc 2 "str.isalpha"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "str.isalpha abcXYZ"; }
