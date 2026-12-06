# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.stripzeros

test_strips_leading_zeros() {
    assert_out 7 "str.stripzeros 007"
    assert_out 42 "str.stripzeros 00042"
    assert_out abc "str.stripzeros abc"
    assert_out 1a "str.stripzeros 01a"
}
test_zero_and_empty() {
    assert_out '' 'str.stripzeros 0'
    assert_out '' 'str.stripzeros 000'
    assert_out '' "str.stripzeros ''"
}
test_outvar_and_bad_name() {
    str.stripzeros 007 v
    assert_eq 7 "$v"
    assert_rc 2 "str.stripzeros 007 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 100 500 'str.stripzeros 007 v'; }
