# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.socat.connect

# socat is a stub in $TEST_DIR/bin while the function runs (it is only looked up, never started), so the
# tests do not depend on what is installed.  PATH is restored before any assertion.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

# -t 86400: socat closes 0.5 s after its input ends unless told to wait, losing a slow reply
test_the_command() {
    _stub_tool socat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.socat.connect h 80 v; _rc=$?
    _o=$(ext.tool.socat.connect example.com 8080)
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 'socat -t 86400 - TCP:h:80' "$v"
    assert_eq 'socat -t 86400 - TCP:example.com:8080' "$_o"
}

test_the_connect_timeout_keeps_decimals() {
    _stub_tool socat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.socat.connect -c 0.5 h 80 a
    ext.tool.socat.connect -c 3 h 80 b
    PATH=$_p
    assert_eq 'socat -t 86400 - TCP:h:80,connect-timeout=0.5' "$a"
    assert_eq 'socat -t 86400 - TCP:h:80,connect-timeout=3' "$b"
}

# -H: the caller keeps its input open, and socat only closes its output -t seconds after the server
# closes, so a day would leave the reader waiting for end of file
test_half_open_use_gets_a_short_wait() {
    _stub_tool socat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.socat.connect -H h 80 a
    ext.tool.socat.connect -H -c 2 h 80 b
    PATH=$_p
    assert_eq 'socat -t 1 - TCP:h:80' "$a"
    assert_eq 'socat -t 1 - TCP:h:80,connect-timeout=2' "$b"
}

test_an_ipv6_host_goes_in_brackets() {
    _stub_tool socat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.socat.connect ::1 80 v
    PATH=$_p
    assert_eq "socat -t 86400 - 'TCP:[::1]:80'" "$v"
}

test_the_words_read_back_through_eval() {
    _stub_tool socat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.socat.connect -c 1 ::1 80 v
    PATH=$_p
    eval "set -- $v"
    assert_eq 5 "$#"
    assert_eq 'TCP:[::1]:80,connect-timeout=1' "$5"
}

test_not_installed_is_status_1_and_clears_outvar() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.tool.socat.connect h 80 v; _a=$?
    _o=$(ext.tool.socat.connect h 80)
    PATH=$_p
    assert_eq 1 "$_a"
    assert_empty "$v"
    assert_empty "$_o"
}

test_bad_arguments_are_status_2() {
    _stub_tool socat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.socat.connect h; _a=$?
    ext.tool.socat.connect h 80 'bad name'; _b=$?
    ext.tool.socat.connect -c x h 80 v; _c=$?
    ext.tool.socat.connect -z h 80 v; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2000 50 'ext.tool.socat.connect -c 2 example.com 80 t'
}
