# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is.hexdigits

test_hex() { for s in 0 f F 0123456789abcdefABCDEF deadBEEF; do assert_ok "is.hexdigits '$s'" "[$s]"; done; }
test_not_hex() { for s in '' g 0x12 '12 34' 'a-g' ½; do assert_fails "is.hexdigits '$s'" "[$s]"; done; }
test_no_prefix_or_length_rule() {
    assert_fails "is.hexdigits 0x12"
    assert_ok "is.hexdigits abc"
}
test_wrong_number_of_arguments() { assert_rc 2 "is.hexdigits"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 'is.hexdigits deadBEEF'; }
