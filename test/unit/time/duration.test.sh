# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.duration

test_known_durations() {
    assert_out '0s' 'time.duration 0'
    assert_out '1s' 'time.duration 1'
    assert_out '1m' 'time.duration 60'
    assert_out '1h 1m 1s' 'time.duration 3661'
    assert_out '1d 1h 1m 1s' 'time.duration 90061'
}

test_negative_duration() {
    assert_out '-1h 1m 1s' 'time.duration -3661'
}

test_into_variable() {
    time.duration 90061 v
    assert_eq '1d 1h 1m 1s' "$v"
}

test_bad_number() {
    assert_rc 2 'time.duration tomorrow'
}

test_bad_variable_name() {
    assert_rc 2 "time.duration 0 'bad name'"
}

test_missing_argument() {
    assert_rc 2 'time.duration'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _budget=500
    assert_perf "$_budget" 500 'time.duration 90061 v'
}
