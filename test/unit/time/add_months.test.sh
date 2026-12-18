# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.add_months

test_adds_months() {
    export TZ=UTC0
    assert_out 1709208000 'time.add_months 1706702400 1'
    assert_out 1711886400 'time.add_months 1706702400 2'
    assert_out 1704024000 'time.add_months 1706702400 -1'
    assert_out 1701345600 'time.add_months 1706702400 -2'
}

test_clamps_the_day() {
    export TZ=UTC0
    assert_out 1709208000 'time.add_months 1706702400 1'
    assert_out 1740744000 'time.add_months 1706702400 13'
}

test_into_variable() {
    export TZ=UTC0
    time.add_months 1706702400 1 v
    assert_eq 1709208000 "$v"
}

test_bad_epoch() {
    assert_rc 2 'time.add_months tomorrow 1'
}

test_bad_months() {
    assert_rc 2 'time.add_months 0 tomorrow'
}

test_bad_variable_name() {
    assert_rc 2 "time.add_months 0 1 'bad name'"
}

test_missing_arguments() {
    assert_rc 2 'time.add_months'
    assert_rc 2 'time.add_months 0'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=100000 ;;  # portable parts/format and time.parse run perl
        *) _budget=50000 ;;
    esac
    assert_perf "$_budget" 10 'time.add_months 1706702400 1 v'
}
