# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.rel
# import: time.seconds

test_past_hours() {
    time.seconds s
    time.rel "$((s - 3600))" v
    assert_eq '1 hour ago' "$v"
}

test_future_days() {
    time.seconds s
    time.rel "$((s + 172800 + 1800))" v   # 30 minutes inside the bucket: the clock moving on between the two reads must not matter
    assert_eq 'in 2 days' "$v"
}

test_weeks_and_years() {
    time.seconds s
    time.rel "$((s - 1209600))" v
    assert_eq '2 weeks ago' "$v"
    time.rel "$((s - 63072000))" v
    assert_eq '2 years ago' "$v"
}

test_now() {
    time.seconds s
    time.rel "$s" v
    assert_match "$v" '^(now|1 second ago)$'
}

test_bad_epoch() {
    assert_rc 2 'time.rel tomorrow'
}

test_bad_variable_name() {
    assert_rc 2 "time.rel 0 'bad name'"
}

test_missing_argument() {
    assert_rc 2 'time.rel'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=25000 ;;  # time.now runs ext.time.now_micro (one date process, about 2 ms on macOS)
        *) _budget=250 ;;
    esac
    assert_perf "$_budget" 20 'time.rel 1700000000 v'
}
