# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.sleep

test_zero_is_allowed() {
    assert_ok 'time.sleep 0'
}

test_fraction_is_allowed() {
    assert_ok 'time.sleep 0.01'
}

test_bad_numbers() {
    assert_rc 2 'time.sleep -1'
    assert_rc 2 'time.sleep 1.2.3'
    assert_rc 2 'time.sleep .5'
    assert_rc 2 'time.sleep 5.'
    assert_rc 2 'time.sleep'
    assert_rc 2 'time.sleep 1 2'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _budget=10000  # sleep is an external command
    assert_perf "$_budget" 10 'time.sleep 0'
}
