# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.perl.now_sec

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_prints_seconds() {
    command -v perl >/dev/null 2>&1 || return 0
    run 'ext.tool.perl.now_sec'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]{9,}$'
}

test_into_variable_and_agrees_with_date() {
    command -v perl >/dev/null 2>&1 || return 0
    ext.tool.perl.now_sec t
    _s=$(date +%s)
    _d=$((_s - t))
    [ "$_d" -ge 0 ] && [ "$_d" -le 2 ] || fail "ext.tool.perl.now_sec says $t, date +%s says $_s"
}

test_value_comes_from_the_perl_on_path() {
    _stub_tool perl 'echo 1700000000'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.perl.now_sec v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1700000000 "$v"
}

test_failing_perl() {
    _stub_tool perl 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.perl.now_sec v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_output_that_is_not_a_number() {
    _stub_tool perl 'echo hello'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.perl.now_sec v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_missing_perl() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.tool.perl.now_sec v; _rc=$?
    _o=$(ext.tool.perl.now_sec)
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
    assert_empty "$_o"
}

test_bad_variable_name() {
    assert_rc 2 'ext.tool.perl.now_sec 1bad'
    assert_rc 2 'ext.tool.perl.now_sec "a-b"'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    command -v perl >/dev/null 2>&1 || return 0
    assert_perf 50000 20 'ext.tool.perl.now_sec t'   # one perl process (6 to 8 ms on macOS)
}
