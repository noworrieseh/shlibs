# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.date.epoch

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

_have() { command -v date >/dev/null 2>&1; }

test_standard_time() {
    _have || return 0
    _tz "$_US"; ext.tool.date.epoch 2023 11 14 22 13 20 v; _rc=$?; _tz_restore
    assert_eq 0 "$_rc"
    assert_eq 1700018000 "$v"
}

test_daylight_saving_time() {
    _have || return 0
    _tz "$_US"; ext.tool.date.epoch 2024 7 1 0 0 0 v; _rc=$?; _tz_restore
    assert_eq 0 "$_rc"
    assert_eq 1719806400 "$v"
}

test_utc_zone_leap_day_and_epoch_zero() {
    _have || return 0
    _tz UTC0
    ext.tool.date.epoch 1970 1 1 0 0 0 a
    ext.tool.date.epoch 2024 2 29 12 0 0 b
    ext.tool.date.epoch 2023 11 14 22 13 20 c
    _tz_restore
    assert_eq 0 "$a"
    assert_eq 1709208000 "$b"
    assert_eq 1700000000 "$c"
}

test_fields_without_leading_zeros() {
    _have || return 0
    _tz UTC0; ext.tool.date.epoch 2023 1 5 3 4 5 v; _rc=$?; _tz_restore
    assert_eq 0 "$_rc"
    assert_eq 1672887845 "$v"
}

# 1900 is the earliest year every tool is asked to do.
test_year_1900() {
    _have || return 0
    _tz UTC0; ext.tool.date.epoch 1900 1 1 0 0 0 v; _rc=$?; _tz_restore
    assert_eq 0 "$_rc"
    assert_eq -2208988800 "$v"
}

test_printed_without_a_variable() {
    _have || return 0
    _tz UTC0; _o=$(ext.tool.date.epoch 2023 11 14 22 13 20); _rc=$?; _tz_restore
    assert_eq 0 "$_rc"
    assert_eq 1700000000 "$_o"
}

test_bad_fields() {
    v=stale
    ext.tool.date.epoch x 1 1 0 0 0 v; assert_eq 2 "$?"
    ext.tool.date.epoch 2023 1.5 1 0 0 0 v; assert_eq 2 "$?"
    ext.tool.date.epoch 2023 1 1 -1 0 0 v; assert_eq 2 "$?"
    ext.tool.date.epoch 2023 1 1 0 0 '' v; assert_eq 2 "$?"
}

test_bad_variable_name_or_argument_count() {
    ext.tool.date.epoch 2023 1 1 0 0 0 1bad; assert_eq 2 "$?"
    ext.tool.date.epoch 2023 1 1 0 0; assert_eq 2 "$?"
    ext.tool.date.epoch; assert_eq 2 "$?"
    ext.tool.date.epoch 2023 1 1 0 0 0 v extra; assert_eq 2 "$?"
}

test_failing_tool() {
    _stub_tool date 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.epoch 2023 11 14 22 13 20 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_missing_tool() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.tool.date.epoch 2023 11 14 22 13 20 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

# GNU date: -d "YYYY-MM-DD HH:MM:SS" answers and -j is never tried.
test_gnu_date_uses_dash_d_with_padded_fields() {
    _stub_tool date "echo \"\$*\" > '$TEST_DIR/args'; echo 1234567890"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.epoch 999 1 5 3 4 5 v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1234567890 "$v"
    assert_eq '-d 0999-01-05 03:04:05 +%s' "$(cat "$TEST_DIR/args")"
}

# BSD date: -d is an illegal option (status 1), so -j -f FORMAT STRING answers.
test_bsd_date_falls_back_to_dash_j_f() {
    _stub_tool date "case \"\$1\" in -d) echo 'date: illegal option -- d' >&2; exit 1 ;; *) echo \"\$*\" > '$TEST_DIR/args'; echo 1234567890 ;; esac"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.epoch 2023 11 14 22 13 20 v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1234567890 "$v"
    assert_eq '-j -f %Y-%m-%d %H:%M:%S 2023-11-14 22:13:20 +%s' "$(cat "$TEST_DIR/args")"
}

# A time date cannot do (inside a DST gap for GNU date, before 1900 for macOS) is status 1, not a
# wrong answer: the next tool answers.
test_a_date_error_is_status_1() {
    _stub_tool date 'echo "date: invalid date" >&2; exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.epoch 2024 3 10 2 30 0 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_output_that_is_not_a_number() {
    _stub_tool date 'echo hello'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.epoch 2023 11 14 22 13 20 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 25000 20 'ext.tool.date.epoch 2023 11 14 22 13 20 t'
}
