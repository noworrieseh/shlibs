# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.isleap

test_leap_years() {
    assert_ok 'time.isleap 2024'
    assert_ok 'time.isleap 2000'
}

test_common_years() {
    assert_rc 1 'time.isleap 2023'
    assert_rc 1 'time.isleap 1900'
}

test_bad_year() {
    assert_rc 2 'time.isleap abc'
    assert_rc 2 'time.isleap'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _budget=100
    assert_perf "$_budget" 500 'time.isleap 2024'
}
