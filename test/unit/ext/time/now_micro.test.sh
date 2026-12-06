# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.time.now_micro
# import: ext.time.now_sec

# The stubs print 1000000000001000 (date, from the nanoseconds 1000000000001000000), 1000000000000002 (python3) and 1000000000000003 (perl),
# so the value says which tool answered.  PATH is limited to the stub directory while
# ext.time.now_micro runs, and the functions are called directly (not through `run`, which needs
# cat); PATH is restored before any assertion.

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_prints_micro() {
    run 'ext.time.now_micro'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]{15,}$'
}

test_into_variable_and_agrees_with_now_sec() {
    ext.time.now_micro m
    ext.time.now_sec s
    _d=$((s - m / 1000000))
    [ "$_d" -ge 0 ] && [ "$_d" -le 2 ] || fail "ext.time.now_micro says $m, now_sec says $s"
}

test_date_is_first_and_ends_the_search() {
    _stub_tool date 'echo 1000000000001000000'
    _stub_tool python3 "echo ran > '$TEST_DIR/python3.ran'; echo 1000000000000002"
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo 1000000000000003"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.now_micro v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1000000000001000 "$v"
    assert_no_file "$TEST_DIR/python3.ran"
    assert_no_file "$TEST_DIR/perl.ran"
}

test_perl_before_python3_when_there_is_no_date() {
    _stub_tool python3 'echo 1000000000000002'
    _stub_tool perl 'echo 1000000000000003'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.now_micro v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1000000000000003 "$v"
}

test_perl_when_it_is_the_only_tool() {
    _stub_tool perl 'echo 1000000000000003'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.now_micro v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1000000000000003 "$v"
}

test_python3_when_it_is_the_only_tool() {
    _stub_tool python3 'echo 1000000000000002'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.now_micro v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1000000000000002 "$v"
}

# perl is cheaper than python3 (6 ms against 30 ms), so perl is tried first and python3 is never
# started when perl answers.
test_perl_is_tried_before_python3() {
    _stub_tool python3 "echo ran > '$TEST_DIR/python3.ran'; echo 1000000000000002"
    _stub_tool perl 'echo 1000000000000003'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.now_micro v; _rc=$?
    PATH=$_p
    assert_eq 1000000000000003 "$v"
    assert_no_file "$TEST_DIR/python3.ran"
}

test_a_failing_tool_passes_to_the_next() {
    _stub_tool date 'exit 1'
    _stub_tool python3 'echo 1000000000000002'
    _stub_tool perl 'echo 1000000000000003'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.now_micro v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1000000000000003 "$v"
}

# BSD date prints a literal N for %N: not a number, so the next tool answers.
test_bsd_date_without_nanoseconds_passes_to_the_next() {
    _stub_tool date 'echo 1000000000N'
    _stub_tool python3 'exit 1'
    _stub_tool perl 'echo 1000000000000003'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.now_micro v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1000000000000003 "$v"
}

test_printed_without_a_variable() {
    _stub_tool date 'echo 1000000000001000000'
    _p=$PATH; PATH=$TEST_DIR/bin
    _o=$(ext.time.now_micro); _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1000000000001000 "$_o"
}

test_no_tool_available() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.time.now_micro v; _rc=$?
    _o=$(ext.time.now_micro)
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
    assert_empty "$_o"
}

test_every_tool_fails() {
    _stub_tool date 'exit 1'
    _stub_tool python3 'exit 1'
    _stub_tool perl 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.now_micro v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_the_setting_chooses_the_tool_order() {
    _stub_tool date 'echo 1000000000001000000'
    _stub_tool perl 'echo 1000000000000003'
    _stub_tool python3 'exit 1'
    local SHLIBS_CFG_ext_time_now_micro='perl date python3'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.now_micro v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1000000000000003 "$v"
}

test_bad_variable_name() {
    assert_rc 2 'ext.time.now_micro 1bad'
    assert_rc 2 'ext.time.now_micro "a-b"'
    assert_rc 2 'ext.time.now_micro a b'
}

# ---- performance ------------------------------------------------------------

# date answers on macOS and GNU, so this is one date process.
test_perf() {
    assert_perf 25000 20 'ext.time.now_micro t'
}
