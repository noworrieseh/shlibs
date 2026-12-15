# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is.digit

test_digits() { assert_ok "is.digit 0123456789"; }
test_not_digits() { for s in '' -1 1.0 ' 1' a1 ½; do assert_fails "is.digit '$s'" "[$s]"; done; }
test_wrong_number_of_arguments() { assert_rc 2 "is.digit"; }

# several arguments: every one must be digits, and the first bad one decides
test_several_all_digits() { assert_ok "is.digit 1 22 333"; }
test_several_one_bad() {
    assert_rc 1 "is.digit 1 x 3" "middle"
    assert_rc 1 "is.digit x 2 3" "first"
    assert_rc 1 "is.digit 1 2 -3" "last"
    assert_rc 1 "is.digit 1 '' 3" "empty"
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "is.digit 12345"; }
