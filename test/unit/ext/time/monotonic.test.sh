# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.time.monotonic

# Stubs print 11 (perl) or 33 (python3) so the order and fall-through show.  date is not a provider.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_stub_all() {
    _stub_tool date "echo ran > '$TEST_DIR/date.ran'; echo 99"
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo 11"
    _stub_tool python3 "echo ran > '$TEST_DIR/python3.ran'; echo 33"
}

test_the_real_tools_give_a_non_decreasing_clock() {
    ext.time.monotonic a; _rc=$?
    assert_eq 0 "$_rc"
    ext.time.monotonic b
    assert_match "$a" '^[0-9]+$'
    [ "$b" -ge "$a" ]; assert_eq 0 "$?"
    _o=$(ext.time.monotonic)
    assert_match "$_o" '^[0-9]+$'
}

test_perl_is_first_and_ends_the_search() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.monotonic v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 11 "$v"
    assert_no_file "$TEST_DIR/python3.ran"
    assert_no_file "$TEST_DIR/date.ran"
}

test_python3_when_perl_fails_and_date_is_never_used() {
    _stub_all
    _stub_tool perl 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.monotonic v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 33 "$v"
    assert_no_file "$TEST_DIR/date.ran"
}

test_every_tool_fails_or_none_exists() {
    _stub_tool perl 'exit 1'
    _stub_tool python3 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.monotonic v; _a=$?
    _o=$(ext.time.monotonic)
    PATH=/nonexistent
    v=stale
    ext.time.monotonic v; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"
    assert_empty "$v"
    assert_empty "$_o"
}

test_bad_arguments_start_no_process() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.monotonic 1bad; _a=$?
    ext.time.monotonic a b; _b=$?
    PATH=$_p
    assert_eq 22 "$_a$_b"
    assert_no_file "$TEST_DIR/perl.ran"
    assert_no_file "$TEST_DIR/python3.ran"
}

# ---- performance ------------------------------------------------------------

# one perl process (about 5 ms on macOS, 3 ms on Linux)
test_perf() {
    assert_perf 40000 20 'ext.time.monotonic t'
}
