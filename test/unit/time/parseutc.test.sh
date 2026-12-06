# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.parseutc

test_parses_utc_fields() {
    assert_out 1700000000 "time.parseutc '2023-11-14T22:13:20' '%Y-%m-%dT%H:%M:%S'"
}

test_ignores_the_local_zone() {
    export TZ=America/New_York
    assert_out 1700000000 "time.parseutc '2023-11-14T22:13:20' '%Y-%m-%dT%H:%M:%S'"
}

test_into_variable() {
    time.parseutc '1970-01-01' '%Y-%m-%d' v
    assert_eq 0 "$v"
}

test_invalid_text() {
    assert_rc 1 "time.parseutc 'not a date' '%Y-%m-%d'"
}

test_bad_variable_name() {
    assert_rc 2 "time.parseutc '2023-11-14' '%Y-%m-%d' 'bad name'"
}

test_missing_arguments() {
    assert_rc 2 'time.parseutc'
    assert_rc 2 "time.parseutc '2023-11-14'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _budget=50000  # one perl process per call
    assert_perf "$_budget" 10 "time.parseutc '2023-11-14T22:13:20' '%Y-%m-%dT%H:%M:%S' v"
}
