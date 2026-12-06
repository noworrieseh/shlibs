# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.days_in_month

test_month_lengths() {
    assert_out 31 'time.days_in_month 2023 1'
    assert_out 28 'time.days_in_month 2023 2'
    assert_out 29 'time.days_in_month 2024 2'
    assert_out 30 'time.days_in_month 2023 4'
    assert_out 31 'time.days_in_month 2023 12'
}

test_into_variable() {
    time.days_in_month 2024 2 v
    assert_eq 29 "$v"
}

test_bad_month() {
    assert_rc 1 'time.days_in_month 2024 0'
    assert_rc 1 'time.days_in_month 2024 13'
}

test_bad_year() {
    assert_rc 2 'time.days_in_month abc 1'
}

test_bad_variable_name() {
    assert_rc 2 "time.days_in_month 2024 1 'bad name'"
}

test_missing_arguments() {
    assert_rc 2 'time.days_in_month'
    assert_rc 2 'time.days_in_month 2024'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _budget=250
    assert_perf "$_budget" 500 'time.days_in_month 2024 2 v'
}
