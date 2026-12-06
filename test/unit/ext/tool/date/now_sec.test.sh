# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.date.now_sec

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_prints_seconds() {
    run 'ext.tool.date.now_sec'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]{9,}$'
}

test_into_variable_and_agrees_with_date() {
    ext.tool.date.now_sec t
    _s=$(date +%s)
    _d=$((_s - t))
    [ "$_d" -ge 0 ] && [ "$_d" -le 2 ] || fail "ext.tool.date.now_sec says $t, date +%s says $_s"
}

test_value_comes_from_the_date_on_path() {
    _stub_tool date 'echo 1700000000'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.now_sec v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1700000000 "$v"
}

test_failing_date() {
    _stub_tool date 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.now_sec v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_output_that_is_not_a_number() {
    _stub_tool date 'echo hello'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.date.now_sec v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_missing_date() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.tool.date.now_sec v; _rc=$?
    _o=$(ext.tool.date.now_sec)
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
    assert_empty "$_o"
}

test_bad_variable_name() {
    assert_rc 2 'ext.tool.date.now_sec 1bad'
    assert_rc 2 'ext.tool.date.now_sec "a-b"'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 25000 20 'ext.tool.date.now_sec t'   # one date process (a few ms)
}
