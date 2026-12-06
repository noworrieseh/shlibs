# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.endswith

test_suffix() { assert_ok "str.endswith fs.file.txt .txt"; assert_fails "str.endswith fs.file.txt .tx"; }
test_whole_string_and_empty_suffix() { assert_ok "str.endswith abc abc"; assert_ok "str.endswith abc ''"; }
test_suffix_is_literal() { assert_fails "str.endswith abc '*'"; assert_ok "str.endswith 'a*' '*'"; }
test_wrong_number_of_arguments() { assert_rc 2 "str.endswith a"; assert_rc 2 "str.endswith a b c"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "str.endswith fs.file.txt .txt"; }
