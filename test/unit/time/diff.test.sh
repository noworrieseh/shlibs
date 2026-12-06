# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.diff

test_subtracts_seconds() {
    assert_out 10 'time.diff 1700000010 1700000000'
    assert_out -10 'time.diff 1700000000 1700000010'
}

test_into_variable() {
    time.diff 5 2 v
    assert_eq 3 "$v"
}

test_bad_numbers() {
    assert_rc 2 'time.diff tomorrow 1'
    assert_rc 2 'time.diff 0 tomorrow'
}

test_bad_variable_name() {
    assert_rc 2 "time.diff 0 1 'bad name'"
}

test_missing_arguments() {
    assert_rc 2 'time.diff'
    assert_rc 2 'time.diff 0'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _budget=250
    assert_perf "$_budget" 500 'time.diff 1700000010 1700000000 v'
}
