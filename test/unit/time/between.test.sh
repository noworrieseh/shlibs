# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.between

test_inside() {
    assert_ok 'time.between 1700000005 1700000000 1700000010'
}

test_inclusive_bounds() {
    assert_ok 'time.between 1700000000 1700000000 1700000010'
    assert_ok 'time.between 1700000010 1700000000 1700000010'
}

test_outside() {
    assert_rc 1 'time.between 1699999999 1700000000 1700000010'
    assert_rc 1 'time.between 1700000011 1700000000 1700000010'
}

test_bad_numbers() {
    assert_rc 2 'time.between tomorrow 0 1'
    assert_rc 2 'time.between 0 tomorrow 1'
    assert_rc 2 'time.between 0 1 tomorrow'
}

test_missing_arguments() {
    assert_rc 2 'time.between'
    assert_rc 2 'time.between 0 1'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _budget=250
    assert_perf "$_budget" 500 'time.between 1700000005 1700000000 1700000010'
}
