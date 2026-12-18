# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.add_years

test_adds_years() {
    export TZ=UTC0
    assert_out 1731622400 'time.add_years 1700000000 1'
    assert_out 1668464000 'time.add_years 1700000000 -1'
}

test_clamps_leap_day() {
    export TZ=UTC0
    assert_out 1740744000 'time.add_years 1709208000 1'
}

test_into_variable() {
    export TZ=UTC0
    time.add_years 1700000000 1 v
    assert_eq 1731622400 "$v"
}

test_bad_epoch() {
    assert_rc 2 'time.add_years tomorrow 1'
}

test_bad_years() {
    assert_rc 2 'time.add_years 0 tomorrow'
}

test_bad_variable_name() {
    assert_rc 2 "time.add_years 0 1 'bad name'"
}

test_missing_arguments() {
    assert_rc 2 'time.add_years'
    assert_rc 2 'time.add_years 0'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=100000 ;;  # portable parts/format and time.parse run perl
        *) _budget=50000 ;;
    esac
    assert_perf "$_budget" 10 'time.add_years 1700000000 1 v'
}
