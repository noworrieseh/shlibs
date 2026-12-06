# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.isempty

test_empty() { assert_ok "str.isempty ''"; }
test_not_empty() { assert_fails "str.isempty a"; assert_fails "str.isempty ' '"; }
test_no_argument_is_a_usage_error() { assert_rc 2 "str.isempty"; assert_rc 2 "str.isempty a b"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "str.isempty ''"; }
