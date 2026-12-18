# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.weekday

test_known_weekdays() {
    export TZ=UTC0
    assert_out 2 'time.weekday 1700000000'
    assert_out 4 'time.weekday 0'
    assert_out 3 'time.weekday -1'
}

test_into_variable() {
    export TZ=UTC0
    time.weekday 1700000000 v
    assert_eq 2 "$v"
}

test_bad_epoch() {
    assert_rc 2 'time.weekday tomorrow'
}

test_bad_variable_name() {
    assert_rc 2 "time.weekday 0 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=50000 ;;  # portable format runs perl
        *) _budget=1000 ;;
    esac
    assert_perf "$_budget" 50 'time.weekday 1700000000 v'
}
