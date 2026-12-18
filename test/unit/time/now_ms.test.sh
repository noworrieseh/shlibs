# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.now_ms

test_prints_milliseconds() {
    run 'time.now_ms'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]{12,}$'
}

test_agrees_with_time_now() {
    time.now us
    time.now_ms ms
    _d=$((ms - us / 1000))
    [ "$_d" -ge -100000 ] && [ "$_d" -le 100000 ] || fail "time.now_ms says $ms, time.now says $us us"
}

test_bad_variable_name() {
    assert_rc 2 'time.now_ms 1bad'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=25000 ;;  # time.now runs ext.time.now_micro (one date process, about 2 ms on macOS)
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 20 'time.now_ms t'
}
