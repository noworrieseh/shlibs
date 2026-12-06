# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.isdst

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

test_summer_is_dst_and_winter_is_not() {
    _have || return 0
    _tz "$_US"
    ext.tool.python3.isdst 1719806400 a; ext.tool.python3.isdst 1700000000 b
    ext.tool.python3.isdst 1719806400 c; _rc=$?
    _tz_restore
    assert_eq 1 "$a"
    assert_eq 0 "$b"
    assert_eq 0 "$_rc"
}

test_into_variable_and_the_current_time() {
    _have || return 0
    ext.tool.python3.isdst '' v; _rc=$?
    assert_eq 0 "$_rc"
    case $v in 0|1) ;; *) fail "not 0 or 1: '$v'" ;; esac
    _tz UTC0; ext.tool.python3.isdst '' u; _tz_restore
    assert_eq 0 "$u"
}

test_epoch_in_the_past_and_zero() {
    _have || return 0
    _tz "$_US"; ext.tool.python3.isdst 0 a; ext.tool.python3.isdst -86400 b; _tz_restore
    assert_eq 0 "$a"
    assert_eq 0 "$b"
}

test_printed_without_a_variable() {
    _have || return 0
    _tz "$_US"; _o=$(ext.tool.python3.isdst 1719806400); _rc=$?; _tz_restore
    assert_eq 0 "$_rc"
    assert_eq 1 "$_o"
}

test_bad_epoch_and_variable_name() {
    v=stale
    ext.tool.python3.isdst abc v; assert_eq 2 "$?"
    ext.tool.python3.isdst 1.5 v; assert_eq 2 "$?"
    ext.tool.python3.isdst 1719806400 1bad; assert_eq 2 "$?"
}

test_failing_tool() {
    _stub_tool python3 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.isdst 1719806400 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_missing_tool() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.tool.python3.isdst 1719806400 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_output_that_is_not_0_or_1() {
    _stub_tool python3 'echo 2'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.isdst 1719806400 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_the_epoch_reaches_the_tool_in_the_environment() {
    _stub_tool python3 "echo \"\$TI_EPOCH\" > '$TEST_DIR/env'; echo 1"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.isdst 1719806400 v; ext.tool.python3.isdst '' w
    PATH=$_p
    assert_eq 1 "$v"
    assert_eq '' "$(cat "$TEST_DIR/env")"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _have || return 0
    assert_perf 250000 10 'ext.tool.python3.isdst 1719806400 t'
}
