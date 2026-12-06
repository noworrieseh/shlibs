# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.epoch

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

# _tz VALUE: set TZ for the next calls (restore with _tz_restore).  A POSIX rule, so no zoneinfo files
# are needed: EST5EDT with the US rules.
_tz() { _tz_old=${TZ-}; _tz_had=${TZ+x}; TZ=$1; export TZ; }
_tz_restore() { if [ -n "$_tz_had" ]; then TZ=$_tz_old; else unset TZ; fi; }
_US='EST5EDT,M3.2.0,M11.1.0'

# The real python3 is used when it is installed; the tests that need it return early otherwise.
_have() { command -v python3 >/dev/null 2>&1; }

test_standard_time() {
    _have || return 0
    _tz "$_US"; ext.tool.python3.epoch 2023 11 14 22 13 20 v; _rc=$?; _tz_restore
    assert_eq 0 "$_rc"
    assert_eq 1700018000 "$v"
}

test_daylight_saving_time() {
    _have || return 0
    _tz "$_US"; ext.tool.python3.epoch 2024 7 1 0 0 0 v; _rc=$?; _tz_restore
    assert_eq 0 "$_rc"
    assert_eq 1719806400 "$v"
}

test_utc_zone_leap_day_and_epoch_zero() {
    _have || return 0
    _tz UTC0
    ext.tool.python3.epoch 1970 1 1 0 0 0 a
    ext.tool.python3.epoch 2024 2 29 12 0 0 b
    ext.tool.python3.epoch 2023 11 14 22 13 20 c
    _tz_restore
    assert_eq 0 "$a"
    assert_eq 1709208000 "$b"
    assert_eq 1700000000 "$c"
}

test_fields_without_leading_zeros() {
    _have || return 0
    _tz UTC0; ext.tool.python3.epoch 2023 1 5 3 4 5 v; _rc=$?; _tz_restore
    assert_eq 0 "$_rc"
    assert_eq 1672887845 "$v"
}

# 1900 is the earliest year every tool is asked to do.
test_year_1900() {
    _have || return 0
    _tz UTC0; ext.tool.python3.epoch 1900 1 1 0 0 0 v; _rc=$?; _tz_restore
    assert_eq 0 "$_rc"
    assert_eq -2208988800 "$v"
}

test_printed_without_a_variable() {
    _have || return 0
    _tz UTC0; _o=$(ext.tool.python3.epoch 2023 11 14 22 13 20); _rc=$?; _tz_restore
    assert_eq 0 "$_rc"
    assert_eq 1700000000 "$_o"
}

test_bad_fields() {
    v=stale
    ext.tool.python3.epoch x 1 1 0 0 0 v; assert_eq 2 "$?"
    ext.tool.python3.epoch 2023 1.5 1 0 0 0 v; assert_eq 2 "$?"
    ext.tool.python3.epoch 2023 1 1 -1 0 0 v; assert_eq 2 "$?"
    ext.tool.python3.epoch 2023 1 1 0 0 '' v; assert_eq 2 "$?"
}

test_bad_variable_name_or_argument_count() {
    ext.tool.python3.epoch 2023 1 1 0 0 0 1bad; assert_eq 2 "$?"
    ext.tool.python3.epoch 2023 1 1 0 0; assert_eq 2 "$?"
    ext.tool.python3.epoch; assert_eq 2 "$?"
    ext.tool.python3.epoch 2023 1 1 0 0 0 v extra; assert_eq 2 "$?"
}

test_failing_tool() {
    _stub_tool python3 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.epoch 2023 11 14 22 13 20 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_missing_tool() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.tool.python3.epoch 2023 11 14 22 13 20 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_the_fields_reach_the_tool_in_the_environment() {
    _stub_tool python3 "echo \"\$TE_Y|\$TE_M|\$TE_D|\$TE_H|\$TE_MI|\$TE_S\" > '$TEST_DIR/env'; echo 1234567890"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.epoch 2023 11 14 22 13 20 v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1234567890 "$v"
    assert_eq '2023|11|14|22|13|20' "$(cat "$TEST_DIR/env")"
}

test_output_that_is_not_a_number() {
    _stub_tool python3 'echo hello'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.epoch 2023 11 14 22 13 20 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

# python3 cannot do every year on every platform (mktime overflows before 1900 on macOS): it either
# answers correctly or fails with status 1, so the next tool is asked.
test_year_1000_is_right_or_status_1() {
    _have || return 0
    _tz UTC0; ext.tool.python3.epoch 1000 1 1 0 0 0 v; _rc=$?; _tz_restore
    case $_rc in
        0) assert_eq -30610224000 "$v" ;;
        1) assert_empty "$v" ;;
        *) fail "status $_rc" ;;
    esac
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _have || return 0
    assert_perf 250000 10 'ext.tool.python3.epoch 2023 11 14 22 13 20 t'
}
