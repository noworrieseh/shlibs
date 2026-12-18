# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.formatutc

test_formats_an_epoch() {
    assert_out '2023-11-14T22:13:20Z' "time.formatutc 1700000000 '%Y-%m-%dT%H:%M:%SZ'"
}

test_epoch_zero() {
    assert_out '1970-01-01T00:00:00Z' "time.formatutc 0 '%Y-%m-%dT%H:%M:%SZ'"
}

test_ignores_the_local_zone() {
    export TZ=America/New_York
    assert_out '2023-11-14T22:13:20Z' "time.formatutc 1700000000 '%Y-%m-%dT%H:%M:%SZ'"
}

test_into_variable() {
    time.formatutc 1700000000 '%Y' v
    assert_eq 2023 "$v"
}

test_bad_epoch() {
    assert_rc 2 "time.formatutc tomorrow '%Y'"
}

test_bad_variable_name() {
    assert_rc 2 "time.formatutc 0 '%Y' 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=50000 ;;  # the portable default runs perl (about 12 ms on macOS)
        ksh) _budget=20000 ;;       # UTC is ext.time.format in ksh (format.ksh): one date, about 4 ms
        *) _budget=1000 ;;
    esac
    assert_perf "$_budget" 100 "time.formatutc 1700000000 '%Y' v"
}
