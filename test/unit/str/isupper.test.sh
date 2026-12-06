# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.isupper

test_upper() { assert_ok "str.isupper ABC"; assert_ok "str.isupper 'ABC-1 X'"; }
test_not() { for s in '' Abc abc 123 -; do assert_fails "str.isupper '$s'" "[$s]"; done; }
test_wrong_number_of_arguments() { assert_rc 2 "str.isupper"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "str.isupper 'ABC-1'"; }
