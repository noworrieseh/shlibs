# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.startswith

test_prefix() { assert_ok "str.startswith hello he"; assert_fails "str.startswith hello lo"; }
test_whole_string_and_empty_prefix() { assert_ok "str.startswith abc abc"; assert_ok "str.startswith abc ''"; assert_ok "str.startswith '' ''"; }
test_longer_prefix_fails() { assert_fails "str.startswith ab abc"; }
test_prefix_is_literal() {
    assert_fails "str.startswith abc '?'" "? is not a pattern"
    assert_ok "str.startswith '*x' '*'"
    assert_fails "str.startswith abc '[a]'"
}
test_wrong_number_of_arguments() { assert_rc 2 "str.startswith a"; assert_rc 2 "str.startswith a b c"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "str.startswith hello he"; }
