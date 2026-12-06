# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.parse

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

_have() { command -v python3 >/dev/null 2>&1; }

test_local_time_and_dst() {
    _have || return 0
    _tz "$_US"
    ext.tool.python3.parse 2023 11 14 22 13 20 0 v; _a=$?
    ext.tool.python3.parse 2024 7 1 0 0 0 0 w; _b=$?
    _tz_restore
    assert_eq 0 "$_a"
    assert_eq 0 "$_b"
    assert_eq 1700018000 "$v"
    assert_eq 1719806400 "$w"
}

test_utc_zone_leap_day_and_epoch_zero() {
    _have || return 0
    _tz "$_US"
    ext.tool.python3.parse 1970 1 1 0 0 0 1 a
    ext.tool.python3.parse 2024 2 29 12 0 0 1 b
    ext.tool.python3.parse 2023 11 14 22 13 20 1 c
    _tz_restore
    assert_eq 0 "$a"
    assert_eq 1709208000 "$b"
    assert_eq 1700000000 "$c"
}

test_years_before_1900() {
    _have || return 0
    ext.tool.python3.parse 1900 1 1 0 0 0 1 a
    ext.tool.python3.parse 0999 1 1 0 0 0 1 b
    assert_eq -2208988800 "$a"
    assert_eq -30641760000 "$b"
}

test_printed_without_a_variable() {
    _have || return 0
    _o=$(ext.tool.python3.parse 2023 11 14 22 13 20 1); _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1700000000 "$_o"
}

test_fields_reach_python3_in_the_environment() {
    _stub_tool python3 "echo \"\$TE_Y|\$TE_M|\$TE_D|\$TE_H|\$TE_MI|\$TE_S|\$TE_U\" > '$TEST_DIR/env'; echo 1234567890"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.parse 2023 11 14 22 13 20 1 v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1234567890 "$v"
    assert_eq '2023|11|14|22|13|20|1' "$(cat "$TEST_DIR/env")"
}

test_bad_fields_flag_variable_or_count() {
    v=stale
    ext.tool.python3.parse x 1 1 0 0 0 0 v; assert_eq 2 "$?"
    ext.tool.python3.parse 2023 1 1 -1 0 0 0 v; assert_eq 2 "$?"
    ext.tool.python3.parse 2023 1 1 0 0 0 2 v; assert_eq 2 "$?"
    ext.tool.python3.parse 2023 1 1 0 0 0 0 1bad; assert_eq 2 "$?"
    ext.tool.python3.parse 2023 1 1 0 0 0; assert_eq 2 "$?"
    ext.tool.python3.parse; assert_eq 2 "$?"
}

test_failing_missing_and_non_numeric_tool() {
    _stub_tool python3 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.parse 2023 11 14 22 13 20 1 v; _a=$?
    PATH=/nonexistent
    ext.tool.python3.parse 2023 11 14 22 13 20 1 v; _b=$?
    PATH=$_p
    printf '#!/bin/sh\necho hello\n' > "$TEST_DIR/bin/python3"; chmod +x "$TEST_DIR/bin/python3"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.parse 2023 11 14 22 13 20 1 v; _c=$?
    PATH=$_p
    assert_eq 111 "$_a$_b$_c"
    assert_empty "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _have || return 0
    assert_perf 250000 10 'ext.tool.python3.parse 2023 11 14 22 13 20 1 t'
}
