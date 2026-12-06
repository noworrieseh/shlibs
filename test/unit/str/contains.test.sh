# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.contains

test_substring() { assert_ok "str.contains hello ell"; assert_fails "str.contains hello elo"; }
test_empty_sub() { assert_ok "str.contains abc ''"; assert_ok "str.contains '' ''"; }
test_sub_is_literal() { assert_fails "str.contains abc 'a*c'"; assert_ok "str.contains 'a*c' '*'"; assert_fails "str.contains abc '[b]'"; }
test_newlines() { assert_ok "str.contains \"\$(printf 'a\\nb')\" \"\$(printf '\\n')b\""; }
test_wrong_number_of_arguments() { assert_rc 2 "str.contains a"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "str.contains hello ell"; }
