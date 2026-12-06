# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.isdigit

test_digits() { assert_ok "str.isdigit 0123456789"; }
test_not_digits() { for s in '' -1 1.0 ' 1' a1 ½; do assert_fails "str.isdigit '$s'" "[$s]"; done; }
test_wrong_number_of_arguments() { assert_rc 2 "str.isdigit"; }

# several arguments: every one must be digits, and the first bad one decides
test_several_all_digits() { assert_ok "str.isdigit 1 22 333"; }
test_several_one_bad() {
    assert_rc 1 "str.isdigit 1 x 3" "middle"
    assert_rc 1 "str.isdigit x 2 3" "first"
    assert_rc 1 "str.isdigit 1 2 -3" "last"
    assert_rc 1 "str.isdigit 1 '' 3" "empty"
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "str.isdigit 12345"; }
