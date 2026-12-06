# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.parse_duration

test_plain_seconds() {
    assert_out 90 'time.parse_duration 90'
    assert_out 0 'time.parse_duration 000'
}

test_compact_units() {
    assert_out 5400 'time.parse_duration 1h30m'
    assert_out 90061 'time.parse_duration 1d1h1m1s'
    assert_out 604800 'time.parse_duration 1w'
}

test_iso_duration() {
    assert_out 5400 'time.parse_duration PT1H30M'
    assert_out 93600 'time.parse_duration P1DT2H'
    assert_out 604800 'time.parse_duration P1W'
}

test_sign() {
    assert_out -90 'time.parse_duration -90'
    assert_out -5400 'time.parse_duration -PT1H30M'
    assert_out 90 'time.parse_duration +90'
}

test_into_variable() {
    time.parse_duration PT1H30M v
    assert_eq 5400 "$v"
}

test_invalid_text() {
    assert_rc 1 "time.parse_duration ''"
    assert_rc 1 'time.parse_duration abc'
    assert_rc 1 'time.parse_duration 1h30'
    assert_rc 1 'time.parse_duration 1.5h'
    assert_rc 1 'time.parse_duration PT'
    assert_rc 1 'time.parse_duration P1D2H'
}

test_bad_variable_name() {
    assert_rc 2 "time.parse_duration 90 'bad name'"
}

test_missing_argument() {
    assert_rc 2 'time.parse_duration'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _budget=1000
    assert_perf "$_budget" 500 'time.parse_duration PT1H30M v'
}
