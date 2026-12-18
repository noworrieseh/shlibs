# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.format

test_formats_an_epoch() {
    export TZ=UTC0
    assert_out '2023-11-14T22:13:20Z' "time.format 1700000000 '%Y-%m-%dT%H:%M:%SZ'"
}

test_into_variable() {
    export TZ=UTC0
    time.format 1700000000 '%Y-%m-%d' v
    assert_eq '2023-11-14' "$v"
}

test_empty_epoch_is_now() {
    run "time.format '' '%Y'"
    assert_match "$OUTL" '^[0-9]{4}$'
}

test_bad_epoch() {
    assert_rc 2 "time.format tomorrow '%Y'"
}

test_bad_variable_name() {
    assert_rc 2 "time.format 0 '%Y' 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=50000 ;;  # the portable default runs perl (about 12 ms on macOS)
        *) _budget=1000 ;;         # printf %()T / strftime
    esac
    assert_perf "$_budget" 100 "time.format 1700000000 '%Y' v"
}
