# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.ncat.connect

# ncat is a stub in $TEST_DIR/bin while the function runs (it is only looked up, never started), so the
# tests do not depend on what is installed.  PATH is restored before any assertion.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_the_command() {
    _stub_tool ncat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.ncat.connect h 80 v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 'ncat h 80' "$v"
}

test_printed_when_there_is_no_outvar() {
    _stub_tool ncat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    _o=$(ext.tool.ncat.connect example.com 8080)
    PATH=$_p
    assert_eq 'ncat example.com 8080' "$_o"
}

test_the_time_limit_is_whole_seconds_rounded_up() {
    _stub_tool ncat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.ncat.connect -c 2.5 h 80 a
    ext.tool.ncat.connect -c 3 h 80 b
    ext.tool.ncat.connect -c 0.2 h 80 c
    ext.tool.ncat.connect -c 0 h 80 d
    ext.tool.ncat.connect -c 007.00 h 80 e
    PATH=$_p
    assert_eq 'ncat -w 3 h 80' "$a"
    assert_eq 'ncat -w 3 h 80' "$b"
    assert_eq 'ncat -w 1 h 80' "$c"
    assert_eq 'ncat -w 0 h 80' "$d"
    assert_eq 'ncat -w 7 h 80' "$e"
}

# ext.tcp.connect passes -H to every tool; ncat needs no change (it keeps reading after input ends)
test_half_close_option_changes_nothing() {
    _stub_tool ncat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.ncat.connect -H h 80 a
    ext.tool.ncat.connect -H -c 2.5 h 80 b
    PATH=$_p
    assert_eq 'ncat h 80' "$a"
    assert_eq 'ncat -w 3 h 80' "$b"
}

test_words_are_quoted_for_eval() {
    _stub_tool ncat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.ncat.connect 'a b' 80 v
    PATH=$_p
    assert_eq "ncat 'a b' 80" "$v"
}

test_not_installed_is_status_1_and_clears_outvar() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.tool.ncat.connect h 80 v; _a=$?
    _o=$(ext.tool.ncat.connect h 80)
    PATH=$_p
    assert_eq 1 "$_a"
    assert_empty "$v"
    assert_empty "$_o"
}

test_bad_arguments_are_status_2() {
    _stub_tool ncat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.ncat.connect h; _a=$?
    ext.tool.ncat.connect h 80 'bad name'; _b=$?
    ext.tool.ncat.connect -c x h 80 v; _c=$?
    ext.tool.ncat.connect -c 1.2.3 h 80 v; _d=$?
    ext.tool.ncat.connect -z h 80 v; _e=$?
    ext.tool.ncat.connect h 80 v extra; _f=$?
    PATH=$_p
    assert_eq 222222 "$_a$_b$_c$_d$_e$_f"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2000 50 'ext.tool.ncat.connect -c 2 example.com 80 t'
}
