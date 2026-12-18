# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.tzname

test_utc_name() {
    export TZ=UTC0
    assert_out UTC 'time.tzname 1700000000'
}

test_new_york_name() {
    export TZ=America/New_York
    assert_out EST 'time.tzname 1700000000'
}

test_current_name() {
    export TZ=UTC0
    assert_out UTC 'time.tzname'
}

test_into_variable() {
    export TZ=UTC0
    time.tzname 1700000000 v
    assert_eq UTC "$v"
}

test_bad_epoch() {
    assert_rc 2 'time.tzname tomorrow'
}

test_bad_variable_name() {
    assert_rc 2 "time.tzname 0 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=50000 ;;  # portable format runs perl
        *) _budget=1000 ;;
    esac
    assert_perf "$_budget" 50 'time.tzname 1700000000 v'
}
