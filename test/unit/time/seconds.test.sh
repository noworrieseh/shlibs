# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.seconds

test_prints_seconds() {
    run 'time.seconds'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]{9,}$'
}

test_into_variable_and_agrees_with_date() {
    time.seconds t
    _s=$(date +%s)
    _d=$((_s - t))
    [ "$_d" -ge 0 ] && [ "$_d" -le 2 ] || fail "time.seconds says $t, date +%s says $_s"
}

test_bad_variable_name() {
    assert_rc 2 'time.seconds 1bad'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=25000 ;;  # time.now runs ext.time.now_micro (one date process, about 2 ms on macOS)
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 20 'time.seconds t'
}
