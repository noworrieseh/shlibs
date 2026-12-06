# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.isdst

test_utc_is_not_dst() {
    export TZ=UTC0
    assert_out 0 'time.isdst 1700000000'
}

test_summer_is_dst() {
    export TZ=America/New_York
    assert_out 1 'time.isdst 1688000000'
}

test_winter_is_not_dst() {
    export TZ=America/New_York
    assert_out 0 'time.isdst 1700000000'
}

test_into_variable() {
    export TZ=UTC0
    time.isdst 1700000000 v
    assert_eq 0 "$v"
}

test_bad_epoch() {
    assert_rc 2 'time.isdst tomorrow'
}

test_bad_variable_name() {
    assert_rc 2 "time.isdst 0 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _budget=25000  # one perl process per call
    assert_perf "$_budget" 10 'time.isdst 1700000000 v'
}
