# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.repeat

test_repeat() { assert_out "ababab" "str.repeat ab 3"; assert_out "" "str.repeat ab 0"; assert_out "x" "str.repeat x 1"; }
test_many() { str.repeat - 100 v; assert_eq 100 "${#v}"; str.repeat ab 37 v; assert_eq 74 "${#v}"; }
test_leading_zeros_are_decimal() { assert_out "xxxxxxxx" "str.repeat x 08"; }
test_empty_string() { assert_out "" "str.repeat '' 5"; }
test_bad_arguments() { assert_rc 2 "str.repeat a"; assert_rc 2 "str.repeat a -1"; assert_rc 2 "str.repeat a x"; assert_rc 2 "str.repeat a 2 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 75 us; grows with log2(COUNT)
    assert_perf 500 500 "str.repeat ab 40 v"
}
