# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.ishex

test_hex() { for s in 0 f F 0123456789abcdefABCDEF deadBEEF; do assert_ok "str.ishex '$s'" "[$s]"; done; }
test_not_hex() { for s in '' g 0x12 '12 34' 'a-g' ½; do assert_fails "str.ishex '$s'" "[$s]"; done; }
test_no_prefix_or_length_rule() {
    assert_fails "str.ishex 0x12"
    assert_ok "str.ishex abc"
}
test_wrong_number_of_arguments() { assert_rc 2 "str.ishex"; assert_rc 2 "str.ishex a b"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 'str.ishex deadBEEF'; }
