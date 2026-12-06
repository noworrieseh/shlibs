# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.date.now_millis
# import: ext.tool.date.now_sec

# ext.tool.date.now_millis runs `date +%s%N` and drops the last 6 digits.  The width forms %3N and %6N are
# GNU only, so they must not be used: macOS date prints them as a literal 3N or 6N.

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

# _with_date BODY: run ext.tool.date.now_millis into v with a date that runs BODY; sets _rc.
_with_date() {
    _stub_tool date "$1"
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.now_millis v; _rc=$?
    PATH=$_p
}

test_prints_millis() {
    run 'ext.tool.date.now_millis'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]{13}$'
}

test_into_variable_and_agrees_with_now_sec() {
    ext.tool.date.now_millis m
    ext.tool.date.now_sec s
    _d=$((s - m / 1000))
    [ "$_d" -ge 0 ] && [ "$_d" -le 2 ] || fail "ext.tool.date.now_millis says $m, now_sec says $s"
}

test_the_nanoseconds_are_truncated() {
    _with_date 'echo 1700000000123456789'
    assert_eq 0 "$_rc"
    assert_eq 1700000000123 "$v"
}

# macOS has no resolution below the microsecond: %N ends in 000.
test_macos_style_microsecond_nanoseconds() {
    _with_date 'echo 1700000000123456000'
    assert_eq 0 "$_rc"
    assert_eq 1700000000123 "$v"
}

test_asks_date_for_nanoseconds_not_a_width() {
    _with_date "echo \"\$*\" > '$TEST_DIR/args'; echo 1700000000123456789"
    assert_eq 0 "$_rc"
    assert_eq '+%s%N' "$(cat "$TEST_DIR/args")"
}

# A date with no %N prints a literal N.
test_date_without_nanoseconds() {
    _with_date 'echo 1700000000N'
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

# macOS date prints the width forms literally, so a stray %3N/%6N would give this.
test_literal_width_output_is_rejected() {
    _with_date 'echo 17000000003N'
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_too_few_digits_is_rejected() {
    _with_date 'echo 1700000000'
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_failing_date() {
    _with_date 'exit 1'
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_missing_date() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.tool.date.now_millis v; _rc=$?
    _o=$(ext.tool.date.now_millis)
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
    assert_empty "$_o"
}

test_bad_variable_name() {
    assert_rc 2 'ext.tool.date.now_millis 1bad'
    assert_rc 2 'ext.tool.date.now_millis "a-b"'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 25000 20 'ext.tool.date.now_millis t'   # one date process (about 2 ms on macOS)
}
