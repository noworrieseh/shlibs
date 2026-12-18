# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.add_days
# import: time.iso8601

test_adds_days() {
    export TZ=UTC0
    assert_out 1700086400 'time.add_days 1700000000 1'
    assert_out 1699913600 'time.add_days 1700000000 -1'
}

test_keeps_the_wall_clock_time() {
    export TZ=UTC0
    time.add_days 1700000000 10 v
    assert_eq '2023-11-24T22:13:20Z' "$(time.iso8601 "$v")"
}

test_into_variable() {
    export TZ=UTC0
    time.add_days 0 1 v
    assert_eq 86400 "$v"
}

test_bad_epoch() {
    assert_rc 2 'time.add_days tomorrow 1'
}

test_bad_days() {
    assert_rc 2 'time.add_days 0 tomorrow'
}

test_bad_variable_name() {
    assert_rc 2 "time.add_days 0 1 'bad name'"
}

test_missing_arguments() {
    assert_rc 2 'time.add_days'
    assert_rc 2 'time.add_days 0'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=100000 ;;  # portable parts/format and time.parse run perl
        *) _budget=50000 ;;
    esac
    assert_perf "$_budget" 10 'time.add_days 1700000000 1 v'
}
