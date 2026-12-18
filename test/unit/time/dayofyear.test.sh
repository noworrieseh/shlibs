# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.dayofyear

test_known_days() {
    export TZ=UTC0
    assert_out 318 'time.dayofyear 1700000000'
    assert_out 1 'time.dayofyear 0'
    assert_out 365 'time.dayofyear -1'
}

test_leap_day() {
    export TZ=UTC0
    assert_out 60 'time.dayofyear 1709208000'
}

test_into_variable() {
    export TZ=UTC0
    time.dayofyear 1700000000 v
    assert_eq 318 "$v"
}

test_bad_epoch() {
    assert_rc 2 'time.dayofyear tomorrow'
}

test_bad_variable_name() {
    assert_rc 2 "time.dayofyear 0 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=50000 ;;  # portable format runs perl
        *) _budget=1000 ;;
    esac
    assert_perf "$_budget" 50 'time.dayofyear 1700000000 v'
}
