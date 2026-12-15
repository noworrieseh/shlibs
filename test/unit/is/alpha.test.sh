# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is.alpha

test_letters() { assert_ok "is.alpha abcXYZ"; }
test_not_letters() { for s in '' a1 'a b' a_b é; do assert_fails "is.alpha '$s'" "[$s]"; done; }
test_wrong_number_of_arguments() { assert_rc 2 "is.alpha"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "is.alpha abcXYZ"; }
