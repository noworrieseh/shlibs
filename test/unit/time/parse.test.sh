# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.parse

test_parses_in_local_time() {
    export TZ=UTC0
    assert_out 1700000000 "time.parse '2023-11-14 22:13:20' '%Y-%m-%d %H:%M:%S'"
}

test_parses_a_date() {
    export TZ=UTC0
    assert_out 1699920000 "time.parse '2023-11-14' '%Y-%m-%d'"
}

test_into_variable() {
    export TZ=UTC0
    time.parse '1970-01-01' '%Y-%m-%d' v
    assert_eq 0 "$v"
}

test_invalid_text() {
    export TZ=UTC0
    assert_rc 1 "time.parse 'not a date' '%Y-%m-%d'"
}

test_bad_variable_name() {
    assert_rc 2 "time.parse '2023-11-14' '%Y-%m-%d' 'bad name'"
}

test_missing_arguments() {
    assert_rc 2 'time.parse'
    assert_rc 2 "time.parse '2023-11-14'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _budget=50000  # one perl process per call
    assert_perf "$_budget" 10 "time.parse '2023-11-14 22:13:20' '%Y-%m-%d %H:%M:%S' v"
}
