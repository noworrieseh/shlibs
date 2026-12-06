# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.add

test_adds_seconds() {
    assert_out 1700000010 'time.add 1700000000 10'
    assert_out 1699999990 'time.add 1700000000 -10'
}

test_into_variable() {
    time.add 0 5 v
    assert_eq 5 "$v"
}

test_bad_numbers() {
    assert_rc 2 'time.add tomorrow 1'
    assert_rc 2 'time.add 0 tomorrow'
}

test_bad_variable_name() {
    assert_rc 2 "time.add 0 1 'bad name'"
}

test_missing_arguments() {
    assert_rc 2 'time.add'
    assert_rc 2 'time.add 0'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _budget=250
    assert_perf "$_budget" 500 'time.add 1700000000 10 v'
}
