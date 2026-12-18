# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.tzoffset

test_utc_offset() {
    export TZ=UTC0
    assert_out 0 'time.tzoffset 1700000000'
}

test_negative_offset() {
    export TZ=America/New_York
    assert_out -18000 'time.tzoffset 1700000000'
}

test_into_variable() {
    export TZ=UTC0
    time.tzoffset 1700000000 v
    assert_eq 0 "$v"
}

test_bad_epoch() {
    assert_rc 2 'time.tzoffset tomorrow'
}

test_bad_variable_name() {
    assert_rc 2 "time.tzoffset 0 'bad name'"
}

test_missing_argument() {
    assert_rc 2 'time.tzoffset'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=50000 ;;  # portable format runs perl
        *) _budget=1000 ;;
    esac
    assert_perf "$_budget" 50 'time.tzoffset 1700000000 v'
}
