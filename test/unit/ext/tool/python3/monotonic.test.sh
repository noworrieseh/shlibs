# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.monotonic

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

test_prints_microseconds() {
    _have || return 0
    ext.tool.python3.monotonic a; _rc=$?
    assert_eq 0 "$_rc"
    assert_match "$a" '^[0-9]+$'
    _o=$(ext.tool.python3.monotonic)
    assert_match "$_o" '^[0-9]+$'
}

test_never_goes_back() {
    _have || return 0
    ext.tool.python3.monotonic a; ext.tool.python3.monotonic b
    [ "$b" -ge "$a" ] || fail "went back: $a then $b"
}

test_output_that_is_not_a_number() {
    _stub_tool python3 'echo hello'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.monotonic v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_bad_variable_name() {
    ext.tool.python3.monotonic 1bad; assert_eq 2 "$?"
    ext.tool.python3.monotonic 'a-b'; assert_eq 2 "$?"
}

test_failing_tool() {
    _stub_tool python3 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.monotonic v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_missing_tool() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.tool.python3.monotonic v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _have || return 0
    assert_perf 250000 10 'ext.tool.python3.monotonic t'
}
