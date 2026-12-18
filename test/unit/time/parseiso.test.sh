# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.parseiso

test_date_and_time_with_z() {
    assert_out 1700000000 "time.parseiso '2023-11-14T22:13:20Z'"
}

test_space_separator() {
    assert_out 1700000000 "time.parseiso '2023-11-14 22:13:20'"
}

test_date_only() {
    assert_out 1699920000 "time.parseiso '2023-11-14'"
}

test_early_year() {
    assert_out -30641760000 "time.parseiso '0999-01-01'"
    assert_out -30610224000 "time.parseiso '1000-01-01'"
}

test_minutes_only() {
    assert_out 1699999980 "time.parseiso '2023-11-14T22:13'"
}

test_fraction_is_dropped() {
    assert_out 1700000000 "time.parseiso '2023-11-14T22:13:20.987654Z'"
}

test_positive_offset() {
    assert_out 1699982000 "time.parseiso '2023-11-14T22:13:20+05:00'"
}

test_negative_offset() {
    assert_out 1700018000 "time.parseiso '2023-11-14T22:13:20-05:00'"
}

test_offset_without_colon() {
    assert_out 1700018000 "time.parseiso '2023-11-14T22:13:20-0500'"
}

test_into_variable() {
    time.parseiso '1970-01-01T00:00:00Z' v
    assert_eq 0 "$v"
}

test_invalid_dates() {
    assert_rc 1 "time.parseiso ''"
    assert_rc 1 "time.parseiso '2023-02-29'"
    assert_rc 1 "time.parseiso '2023-13-01'"
    assert_rc 1 "time.parseiso '2023-00-01'"
    assert_rc 1 "time.parseiso '2023-11-31'"
    assert_rc 1 "time.parseiso '23-11-14'"
}

test_invalid_times() {
    assert_rc 1 "time.parseiso '2023-11-14T24:00:00Z'"
    assert_rc 1 "time.parseiso '2023-11-14T22:60:00Z'"
    assert_rc 1 "time.parseiso '2023-11-14T22:13:60Z'"
    assert_rc 1 "time.parseiso '2023-11-14T22:13:20+24:00'"
    assert_rc 1 "time.parseiso '2023-11-14T22:13:20.abcZ'"
}

test_bad_variable_name() {
    assert_rc 2 "time.parseiso '2023-11-14' 'bad name'"
}

test_missing_argument() {
    assert_rc 2 'time.parseiso'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=5000 ;;  # portable string handling and arrays
        *) _budget=1000 ;;
    esac
    assert_perf "$_budget" 500 "time.parseiso '2023-11-14T22:13:20Z' v"
}
