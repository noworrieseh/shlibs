# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.format
# import: ext.tool.date.format

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

# The real python3 is used when it is installed; the tests that need it return early otherwise.
_have() { command -v python3 >/dev/null 2>&1; }

# 1700000000 is 2023-11-14 22:13:20 UTC, a Tuesday.
test_utc_epoch() {
    _have || return 0
    ext.tool.python3.format -u 1700000000 '%Y-%m-%d %H:%M:%S' v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '2023-11-14 22:13:20' "$v"
}

test_epoch_zero_and_negative() {
    _have || return 0
    ext.tool.python3.format -u 0 '%Y-%m-%d %H:%M:%S' a
    ext.tool.python3.format -u -1 '%Y-%m-%d %H:%M:%S' b
    assert_eq '1970-01-01 00:00:00' "$a"
    assert_eq '1969-12-31 23:59:59' "$b"
}

test_local_time_follows_TZ() {
    _have || return 0
    _tz=${TZ-}; _had=${TZ+x}
    TZ=EST5; export TZ
    ext.tool.python3.format 1700000000 '%Y-%m-%d %H:%M:%S' v; _rc=$?
    if [ -n "$_had" ]; then TZ=$_tz; else unset TZ; fi
    assert_eq 0 "$_rc"
    assert_eq '2023-11-14 17:13:20' "$v"
}

test_utc_ignores_TZ() {
    _have || return 0
    _tz=${TZ-}; _had=${TZ+x}
    TZ=EST5; export TZ
    ext.tool.python3.format -u 1700000000 '%H' v
    if [ -n "$_had" ]; then TZ=$_tz; else unset TZ; fi
    assert_eq 22 "$v"
}

# strftime takes %z and %Z from the local zone, even for UTC fields: -u must give date -u's +0000 and UTC.
test_utc_zone_fields_are_utc() {
    _have || return 0
    _tz=${TZ-}; _had=${TZ+x}
    TZ=America/Toronto; export TZ
    ext.tool.python3.format -u 1700000000 '%z %Z' a; _rc=$?
    ext.tool.python3.format 1700000000 '%z %Z' b
    if [ -n "$_had" ]; then TZ=$_tz; else unset TZ; fi
    assert_eq 0 "$_rc"
    assert_eq '+0000 UTC' "$a"
    assert_eq '-0500 EST' "$b"
}

test_empty_epoch_is_now() {
    ext.tool.python3.format '' '%Y' y; _rc=$?
    assert_eq 0 "$_rc"
    assert_match "$y" '^[0-9]{4}$'
    # the UTC hour, read before and after (so an hour boundary cannot fail the test)
    _a=$(date -u +%H)
    ext.tool.python3.format -u '' '%H' h
    _b=$(date -u +%H)
    [ "$h" = "$_a" ] || [ "$h" = "$_b" ] || fail "UTC hour is $_a/$_b, formatted $h"
}

test_printed_without_a_variable() {
    _have || return 0
    _o=$(ext.tool.python3.format -u 1700000000 '%Y'); _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 2023 "$_o"
}

test_format_with_spaces_quotes_and_shell_characters() {
    _have || return 0
    ext.tool.python3.format -u 1700000000 '%Y "q" $x `y` '"'"'z'"'"' %% \ ;' v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '2023 "q" $x `y` '"'"'z'"'"' % \ ;' "$v"
}

test_an_empty_result_is_a_result() {
    _have || return 0
    v=stale
    ext.tool.python3.format -u 1700000000 '' v; _rc=$?
    assert_eq 0 "$_rc"
    assert_empty "$v"
}

test_bad_epoch() {
    v=stale
    ext.tool.python3.format -u abc '%Y' v; assert_eq 2 "$?"
    ext.tool.python3.format -u 1.5 '%Y' v; assert_eq 2 "$?"
    ext.tool.python3.format -u 12345678901234567 '%Y' v; assert_eq 2 "$?"
    ext.tool.python3.format -u -- '%Y' v; assert_eq 2 "$?"
}

test_bad_variable_name_or_arguments() {
    ext.tool.python3.format -u 1700000000 '%Y' 1bad; assert_eq 2 "$?"
    ext.tool.python3.format -u 1700000000 '%Y' 'a-b'; assert_eq 2 "$?"
    ext.tool.python3.format -u 1700000000; assert_eq 2 "$?"
    ext.tool.python3.format; assert_eq 2 "$?"
}

test_failing_tool() {
    _stub_tool python3 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.format -u 1700000000 '%Y' v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_missing_tool() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.tool.python3.format -u 1700000000 '%Y' v; _rc=$?
    _o=$(ext.tool.python3.format -u 1700000000 '%Y')
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
    assert_empty "$_o"
}

test_the_arguments_reach_the_tool_in_the_environment_not_the_program() {
    _stub_tool python3 'echo "$TF_EPOCH|$TF_FMT|$TF_UTC"'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.format -u 1700000000 '%Y $x `y`' v; _rc=$?
    ext.tool.python3.format '' '%Y' w
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq '1700000000|%Y $x `y`|1' "$v"
    assert_eq '|%Y|0' "$w"
}

# Day and month names follow LC_TIME, as date's do (python3 alone ignores it unless asked to).  Needs
# the fr_FR.UTF-8 locale; skipped when date does not know it.
test_names_follow_LC_TIME_like_date() {
    _have || return 0
    _l=${LC_ALL-}; _had=${LC_ALL+x}
    LC_ALL=fr_FR.UTF-8; export LC_ALL
    ext.tool.date.format -u 1700000000 '%A %B' _d
    ext.tool.python3.format -u 1700000000 '%A %B' _t
    if [ -n "$_had" ]; then LC_ALL=$_l; else unset LC_ALL; fi
    case $_d in 'Tuesday November'|'') return 0 ;; esac
    assert_eq "$_d" "$_t"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _have || return 0
    assert_perf 250000 10 'ext.tool.python3.format -u 1700000000 %Y t'
}
