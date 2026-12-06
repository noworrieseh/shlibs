# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tcp.connect

# The tools are stubs in $TEST_DIR/bin while the function runs (they are only looked up, never started).
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_stub_all() { _stub_tool nc 'exit 0'; _stub_tool ncat 'exit 0'; _stub_tool socat 'exit 0'; }
# _first [OPTIONS]: the program ext.tcp.connect picks with all three installed
_first() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tcp.connect "$@" h 80 _c
    PATH=$_p
    _w=${_c%% *}
}

test_nc_is_first_then_socat_then_ncat() {
    _first; assert_eq nc "$_w"
    rm -f "$TEST_DIR/bin/nc"
    _p=$PATH; PATH=$TEST_DIR/bin; ext.tcp.connect h 80 _c; PATH=$_p
    assert_eq socat "${_c%% *}"
    rm -f "$TEST_DIR/bin/socat"
    _p=$PATH; PATH=$TEST_DIR/bin; ext.tcp.connect h 80 _c; PATH=$_p
    assert_eq ncat "${_c%% *}"
}

# the half-closing tools first; GNU nc resets, so nc is the last resort
test_half_close_prefers_ncat_then_socat_then_nc() {
    _first -H; assert_eq ncat "$_w"
    rm -f "$TEST_DIR/bin/ncat"
    _p=$PATH; PATH=$TEST_DIR/bin; ext.tcp.connect -H h 80 _c; PATH=$_p
    assert_eq socat "${_c%% *}"
    rm -f "$TEST_DIR/bin/socat"
    _p=$PATH; PATH=$TEST_DIR/bin; ext.tcp.connect -H h 80 _c; PATH=$_p
    assert_eq nc "${_c%% *}"
}

test_the_setting_names_the_tool_even_with_half_close() {
    local SHLIBS_CFG_ext_tcp_connect=nc SHLIBS_CFG_ext_tcp_connect_h=nc
    _first; assert_eq nc "$_w"
    _first -H; assert_eq 'nc h 80' "$_c"
    SHLIBS_CFG_ext_tcp_connect_h=ncat
    _first -H; assert_eq 'ncat h 80' "$_c"
    SHLIBS_CFG_ext_tcp_connect_h=socat
    _first -H; assert_eq 'socat -t 1 - TCP:h:80' "$_c"
}

test_the_setting_does_not_fall_back_to_a_default_tool() {
    _stub_all
    local SHLIBS_CFG_ext_tcp_connect=socat
    rm -f "$TEST_DIR/bin/socat"
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tcp.connect h 80 v; _a=$?
    PATH=$_p
    assert_eq 1 "$_a" 'nc and ncat are installed but not configured'
    assert_empty "$v"
}

test_half_close_reaches_socat() {
    local SHLIBS_CFG_ext_tcp_connect_h=socat
    _first -H; assert_eq 'socat -t 1 - TCP:h:80' "$_c"
    _first -H -c 3; assert_eq 'socat -t 1 - TCP:h:80,connect-timeout=3' "$_c"
    SHLIBS_CFG_ext_tcp_connect_h=ncat
    _first -H; assert_eq 'ncat h 80' "$_c"
}

test_the_time_limit_reaches_the_tool() {
    local SHLIBS_CFG_ext_tcp_connect='nc socat ncat'
    _first -c 2.5; assert_eq 'nc -w 3 h 80' "$_c"
    SHLIBS_CFG_ext_tcp_connect=socat
    _first -c 2.5; assert_eq 'socat -t 86400 - TCP:h:80,connect-timeout=2.5' "$_c"
    local SHLIBS_CFG_ext_tcp_connect_h=socat
    _first -H -c 3; assert_eq 'socat -t 1 - TCP:h:80,connect-timeout=3' "$_c"
}

test_printed_without_outvar() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    _o=$(ext.tcp.connect h 80)
    PATH=$_p
    assert_eq 'nc h 80' "$_o"
}

test_none_installed() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.tcp.connect h 80 v; _a=$?
    _o=$(ext.tcp.connect -H h 80)
    PATH=$_p
    assert_eq 1 "$_a"
    assert_empty "$v"
    assert_empty "$_o"
}

test_bad_arguments_are_status_2() {
    _stub_all
    local SHLIBS_CFG_ext_tcp_connect='nc socat ncat'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tcp.connect h; _a=$?
    ext.tcp.connect -T socat h 80 v; _b=$?
    ext.tcp.connect -c x h 80 v; _c=$?
    ext.tcp.connect h 80 'bad name'; _d=$?
    ext.tcp.connect -z h 80 v; _e=$?
    SHLIBS_CFG_ext_tcp_connect='nc bogus'
    ext.tcp.connect h 80 v; _f=$?
    PATH=$_p
    assert_eq 222222 "$_a$_b$_c$_d$_e$_f"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2000 50 'ext.tcp.connect -c 2 -H example.com 80 t'
}
