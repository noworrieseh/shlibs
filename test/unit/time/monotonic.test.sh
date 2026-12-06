# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.monotonic

test_prints_microseconds() {
    run 'time.monotonic'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]+$'
}

test_never_goes_back() {
    time.monotonic a
    time.monotonic b
    time.monotonic c
    [ "$a" -le "$b" ] && [ "$b" -le "$c" ] || fail "readings went back: $a $b $c"
}

test_bad_variable_name() {
    assert_rc 2 'time.monotonic 1bad'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _budget=25000  # one perl process per call
    assert_perf "$_budget" 10 'time.monotonic t'
}
