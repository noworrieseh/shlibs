# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.date.format

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

# 1700000000 is 2023-11-14 22:13:20 UTC, a Tuesday.
test_utc_epoch() {
    ext.tool.date.format -u 1700000000 '%Y-%m-%d %H:%M:%S' v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '2023-11-14 22:13:20' "$v"
}

test_epoch_zero_and_negative() {
    ext.tool.date.format -u 0 '%Y-%m-%d %H:%M:%S' a
    ext.tool.date.format -u -1 '%Y-%m-%d %H:%M:%S' b
    assert_eq '1970-01-01 00:00:00' "$a"
    assert_eq '1969-12-31 23:59:59' "$b"
}

test_local_time_follows_TZ() {
    _tz=${TZ-}; _had=${TZ+x}
    TZ=EST5; export TZ
    ext.tool.date.format 1700000000 '%Y-%m-%d %H:%M:%S' v; _rc=$?
    if [ -n "$_had" ]; then TZ=$_tz; else unset TZ; fi
    assert_eq 0 "$_rc"
    assert_eq '2023-11-14 17:13:20' "$v"
}

test_utc_ignores_TZ() {
    _tz=${TZ-}; _had=${TZ+x}
    TZ=EST5; export TZ
    ext.tool.date.format -u 1700000000 '%H' v
    if [ -n "$_had" ]; then TZ=$_tz; else unset TZ; fi
    assert_eq 22 "$v"
}

test_empty_epoch_is_now() {
    ext.tool.date.format '' '%Y' y; _rc=$?
    assert_eq 0 "$_rc"
    assert_match "$y" '^[0-9]{4}$'
    # the UTC hour, read before and after (so an hour boundary cannot fail the test)
    _a=$(date -u +%H)
    ext.tool.date.format -u '' '%H' h
    _b=$(date -u +%H)
    [ "$h" = "$_a" ] || [ "$h" = "$_b" ] || fail "UTC hour is $_a/$_b, formatted $h"
}

test_printed_without_a_variable() {
    _o=$(ext.tool.date.format -u 1700000000 '%Y'); _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 2023 "$_o"
}

test_format_with_spaces_quotes_and_shell_characters() {
    ext.tool.date.format -u 1700000000 '%Y "q" $x `y` '"'"'z'"'"' %% \ ;' v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '2023 "q" $x `y` '"'"'z'"'"' % \ ;' "$v"
}

test_an_empty_result_is_a_result() {
    v=stale
    ext.tool.date.format -u 1700000000 '' v; _rc=$?
    assert_eq 0 "$_rc"
    assert_empty "$v"
}

test_bad_epoch() {
    v=stale
    ext.tool.date.format -u abc '%Y' v; assert_eq 2 "$?"
    ext.tool.date.format -u 1.5 '%Y' v; assert_eq 2 "$?"
    ext.tool.date.format -u 12345678901234567 '%Y' v; assert_eq 2 "$?"
    ext.tool.date.format -u -- '%Y' v; assert_eq 2 "$?"
}

test_bad_variable_name_or_arguments() {
    ext.tool.date.format -u 1700000000 '%Y' 1bad; assert_eq 2 "$?"
    ext.tool.date.format -u 1700000000 '%Y' 'a-b'; assert_eq 2 "$?"
    ext.tool.date.format -u 1700000000; assert_eq 2 "$?"
    ext.tool.date.format; assert_eq 2 "$?"
}

test_failing_tool() {
    _stub_tool date 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.format -u 1700000000 '%Y' v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_missing_tool() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.tool.date.format -u 1700000000 '%Y' v; _rc=$?
    _o=$(ext.tool.date.format -u 1700000000 '%Y')
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
    assert_empty "$_o"
}

# GNU date: -d @SECONDS answers and -r is never tried.
test_gnu_date_uses_dash_d() {
    _stub_tool date "echo \"\$*\" > '$TEST_DIR/args'; echo gnu"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.format -u 1700000000 '%Y' v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq gnu "$v"
    assert_eq '-u -d @1700000000 +%Y' "$(cat "$TEST_DIR/args")"
}

# BSD date: -d is an illegal option (status 1), so -r SECONDS answers.
test_bsd_date_falls_back_to_dash_r() {
    _stub_tool date "case \"\$*\" in *\" -d \"*|\"-d \"*) echo 'date: illegal option -- d' >&2; exit 1 ;; *) echo \"\$*\" > '$TEST_DIR/args'; echo bsd ;; esac"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.format 1700000000 '%Y' v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq bsd "$v"
    assert_eq '-r 1700000000 +%Y' "$(cat "$TEST_DIR/args")"
}

test_bsd_negative_epoch_and_utc() {
    _stub_tool date "case \"\$*\" in *\" -d \"*|\"-d \"*|\"-u -d \"*) exit 1 ;; *) echo \"\$*\" > '$TEST_DIR/args'; echo bsd ;; esac"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.format -u -5 '%Y' v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq '-u -r -5 +%Y' "$(cat "$TEST_DIR/args")"
}

# GNU date's -r takes a file: a file named like the epoch must not be formatted if -d failed.
test_dash_r_is_not_tried_when_a_file_has_the_epoch_as_its_name() {
    : > 1700000000
    _stub_tool date "case \"\$*\" in *\" -d \"*|\"-d \"*) exit 1 ;; *) echo \"\$*\" > '$TEST_DIR/args'; echo mtime ;; esac"
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.format 1700000000 '%Y' v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
    assert_no_file "$TEST_DIR/args"
}

test_the_current_time_uses_no_epoch_flag() {
    _stub_tool date "echo \"\$*\" > '$TEST_DIR/args'; echo now"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.format '' '%Y' v
    ext.tool.date.format -u '' '%Y' w
    PATH=$_p
    assert_eq now "$v"
    assert_eq '-u +%Y' "$(cat "$TEST_DIR/args")"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 25000 20 'ext.tool.date.format -u 1700000000 %Y t'
}
