# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.time.format

# The stubs print which tool answered (date: D, perl: P, python3: Y) and record their arguments, so
# the order and the fall-through can be seen.  PATH is limited to the stub directory while
# ext.time.format runs, and the functions are called directly (not through `run`, which needs cat);
# PATH is restored before any assertion.

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

# _stub_all: all three tools answer, each recording that it ran.
_stub_all() {
    _stub_tool date "echo ran > '$TEST_DIR/date.ran'; echo \"\$*\" > '$TEST_DIR/date.args'; echo D"
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo P"
    _stub_tool python3 "echo ran > '$TEST_DIR/python3.ran'; echo Y"
}

test_formats_with_the_real_tools() {
    ext.time.format -u 1700000000 '%Y-%m-%d %H:%M:%S' v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '2023-11-14 22:13:20' "$v"
    _o=$(ext.time.format -u 1700000000 '%H')
    assert_eq 22 "$_o"
}

test_local_time_and_the_current_time() {
    ext.time.format '' '%Y' y
    assert_match "$y" '^[0-9]{4}$'
}

test_date_is_first_and_ends_the_search() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.format -u 1700000000 '%Y' v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq D "$v"
    assert_no_file "$TEST_DIR/perl.ran"
    assert_no_file "$TEST_DIR/python3.ran"
}

test_the_utc_flag_and_the_arguments_reach_the_tool() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.format -u 1700000000 '%Y %H' v
    PATH=$_p
    assert_eq '-u -d @1700000000 +%Y %H' "$(cat "$TEST_DIR/date.args")"
}

test_perl_when_date_fails_and_python3_is_not_started() {
    _stub_all
    _stub_tool date 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.format -u 1700000000 '%Y' v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq P "$v"
    assert_no_file "$TEST_DIR/python3.ran"
}

test_perl_when_there_is_no_date() {
    _stub_tool perl 'echo P'
    _stub_tool python3 'echo Y'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.format -u 1700000000 '%Y' v
    PATH=$_p
    assert_eq P "$v"
}

test_python3_when_date_and_perl_fail() {
    _stub_tool date 'exit 1'
    _stub_tool perl 'exit 1'
    _stub_tool python3 'echo Y'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.format -u 1700000000 '%Y' v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq Y "$v"
}

test_python3_when_it_is_the_only_tool() {
    _stub_tool python3 'echo Y'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.format 1700000000 '%Y' v
    PATH=$_p
    assert_eq Y "$v"
}

test_every_tool_fails() {
    _stub_tool date 'exit 1'
    _stub_tool perl 'exit 1'
    _stub_tool python3 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.format -u 1700000000 '%Y' v; _rc=$?
    _o=$(ext.time.format -u 1700000000 '%Y')
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
    assert_empty "$_o"
}

test_no_tool_available() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.time.format 1700000000 '%Y' v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

# A bad argument is status 2 before any process starts.
test_bad_arguments_start_no_process() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.format -u abc '%Y' v; _a=$?
    ext.time.format 1700000000 '%Y' 1bad; _b=$?
    ext.time.format 1700000000; _c=$?
    ext.time.format -u 99999999999999999 '%Y' v; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
    assert_no_file "$TEST_DIR/date.ran"
    assert_no_file "$TEST_DIR/perl.ran"
    assert_no_file "$TEST_DIR/python3.ran"
}

# ---- performance ------------------------------------------------------------

# one date process (about 2 ms on macOS); a failing -d on BSD date is a few ms more
test_perf() {
    assert_perf 25000 20 'ext.time.format -u 1700000000 %Y t'
}
