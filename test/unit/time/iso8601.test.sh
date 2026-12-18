# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.iso8601

test_formats_an_epoch() {
    assert_out '2023-11-14T22:13:20Z' 'time.iso8601 1700000000'
}

test_epoch_zero() {
    assert_out '1970-01-01T00:00:00Z' 'time.iso8601 0'
}

test_negative_epoch() {
    assert_out '1969-12-31T23:59:59Z' 'time.iso8601 -1'
}

test_early_year() {
    assert_out '0999-01-01T00:00:00Z' 'time.iso8601 -30641760000'
    assert_out '1000-01-01T00:00:00Z' 'time.iso8601 -30610224000'
}

test_into_variable() {
    time.iso8601 1700000000 v
    assert_eq '2023-11-14T22:13:20Z' "$v"
}

test_bad_epoch() {
    assert_rc 2 "time.iso8601 tomorrow"
}

test_bad_variable_name() {
    assert_rc 2 "time.iso8601 0 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=5000 ;;  # portable array emulation
        *) _budget=2500 ;;
    esac
    assert_perf "$_budget" 500 'time.iso8601 1700000000 v'
}
