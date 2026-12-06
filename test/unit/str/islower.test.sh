# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.islower

test_lower() { assert_ok "str.islower abc"; assert_ok "str.islower 'abc-1 x'"; }
test_not() { for s in '' aBc ABC 123 -; do assert_fails "str.islower '$s'" "[$s]"; done; }
test_wrong_number_of_arguments() { assert_rc 2 "str.islower"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "str.islower 'abc-1'"; }
