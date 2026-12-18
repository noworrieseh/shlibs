# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.same_day

test_same_day() {
    export TZ=UTC0
    assert_ok 'time.same_day 1700000000 1699920000'
}

test_different_days() {
    export TZ=UTC0
    assert_rc 1 'time.same_day 1700000000 1700086400'
}

test_bad_epoch() {
    assert_rc 2 'time.same_day tomorrow 0'
}

test_missing_arguments() {
    assert_rc 2 'time.same_day'
    assert_rc 2 'time.same_day 0'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=100000 ;;  # two portable format calls run perl
        *) _budget=2500 ;;
    esac
    assert_perf "$_budget" 20 'time.same_day 1700000000 1699920000'
}
