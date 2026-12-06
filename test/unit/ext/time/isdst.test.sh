# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.time.isdst

# Stubs print 1 (perl) or 0 (python3) so the order and fall-through show.  date is not a provider.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_stub_all() {
    _stub_tool date "echo ran > '$TEST_DIR/date.ran'; echo 1"
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo 1"
    _stub_tool python3 "echo ran > '$TEST_DIR/python3.ran'; echo 0"
}

test_the_real_tools_know_dst() {
    ext.time.isdst 1700000000 v; _rc=$?
    assert_eq 0 "$_rc"
    assert_match "$v" '^[01]$'
    ext.time.isdst '' v; assert_match "$v" '^[01]$'
    _o=$(ext.time.isdst 1700000000)
    assert_match "$_o" '^[01]$'
}

test_perl_is_first_and_ends_the_search() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.isdst 1700000000 v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1 "$v"
    assert_no_file "$TEST_DIR/python3.ran"
    assert_no_file "$TEST_DIR/date.ran"
}

test_python3_when_perl_fails_and_date_is_never_used() {
    _stub_all
    _stub_tool perl 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.isdst 1700000000 v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 0 "$v"
    assert_no_file "$TEST_DIR/date.ran"
}

test_every_tool_fails_or_none_exists() {
    _stub_tool perl 'exit 1'
    _stub_tool python3 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.isdst 1700000000 v; _a=$?
    _o=$(ext.time.isdst 1700000000)
    PATH=/nonexistent
    v=stale
    ext.time.isdst 1700000000 v; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"
    assert_empty "$v"
    assert_empty "$_o"
}

test_bad_arguments_start_no_process() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.isdst abc v; _a=$?
    ext.time.isdst 1700000000 1bad; _b=$?
    ext.time.isdst 1 2 3; _c=$?
    PATH=$_p
    assert_eq 222 "$_a$_b$_c"
    assert_no_file "$TEST_DIR/perl.ran"
    assert_no_file "$TEST_DIR/python3.ran"
}

# ---- performance ------------------------------------------------------------

# one perl process (about 4 ms on macOS, 1 ms on Linux)
test_perf() {
    assert_perf 40000 20 'ext.time.isdst 1700000000 t'
}
