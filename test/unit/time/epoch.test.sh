# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.epoch

test_converts_fields() {
    export TZ=UTC0
    assert_out 1700000000 'time.epoch 2023 11 14 22 13 20'
}

test_missing_time_fields_are_zero() {
    export TZ=UTC0
    assert_out 1699920000 'time.epoch 2023 11 14'
}

test_leap_day() {
    export TZ=UTC0
    assert_out 1709208000 'time.epoch 2024 2 29 12 0 0'
}

test_early_years() {
    export TZ=UTC0
    assert_out -30641760000 'time.epoch 999 1 1 0 0 0'
    assert_out -30610224000 'time.epoch 1000 1 1 0 0 0'
}

test_into_variable() {
    export TZ=UTC0
    time.epoch 1970 1 1 0 0 0 v
    assert_eq 0 "$v"
}

test_invalid_fields() {
    export TZ=UTC0
    assert_rc 1 'time.epoch 2023 13 1'
    assert_rc 1 'time.epoch 2023 2 29'
    assert_rc 1 'time.epoch 2023 11 14 24'
    assert_rc 1 'time.epoch 2023 11 14 22 60'
    assert_rc 1 'time.epoch 2023 11 14 22 13 60'
    assert_rc 1 'time.epoch 0 1 1'
    assert_rc 1 'time.epoch 10000 1 1'
}

test_bad_fields() {
    assert_rc 2 'time.epoch x 1 1'
    assert_rc 2 'time.epoch 2023 x 1'
    assert_rc 2 'time.epoch 2023 1 x'
}

test_bad_variable_name() {
    assert_rc 2 "time.epoch 2023 1 1 0 0 0 'bad name'"
}

test_missing_arguments() {
    assert_rc 2 'time.epoch'
    assert_rc 2 'time.epoch 2023 1'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _budget=50000  # Time::Local runs perl
    assert_perf "$_budget" 10 'time.epoch 2023 11 14 22 13 20 v'
}
