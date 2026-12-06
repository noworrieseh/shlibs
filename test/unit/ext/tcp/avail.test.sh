# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tcp.avail

_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_stub_all() { _stub_tool nc 'exit 0'; _stub_tool ncat 'exit 0'; _stub_tool socat 'exit 0'; _stub_tool python3 'exit 0'; }

test_none_installed() {
    _p=$PATH; PATH=/nonexistent
    ext.tcp.avail; _a=$?
    ext.tcp.avail -H; _b=$?
    ext.tcp.avail -F; _c=$?
    PATH=$_p
    assert_eq 111 "$_a$_b$_c"
}

test_any_one_tool_is_enough() {
    for _t in nc ncat socat; do
        rm -rf "$TEST_DIR/bin"
        _stub_tool "$_t" 'exit 0'
        _p=$PATH; PATH=$TEST_DIR/bin
        ext.tcp.avail; _a=$?
        PATH=$_p
        assert_eq 0 "$_a" "$_t"
    done
}

test_netcat_counts_as_nc() {
    _stub_tool netcat 'exit 0'
    local SHLIBS_CFG_ext_tcp_connect=nc
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tcp.avail; _a=$?
    PATH=$_p
    assert_eq 0 "$_a"
}

test_the_setting_is_the_whole_connector_order() {
    _stub_all
    local SHLIBS_CFG_ext_tcp_connect=ncat
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tcp.avail; _a=$?
    PATH=$_p; rm -f "$TEST_DIR/bin/ncat"; PATH=$TEST_DIR/bin
    ext.tcp.avail; _b=$?
    SHLIBS_CFG_ext_tcp_connect='socat nc'
    ext.tcp.avail; _c=$?
    PATH=$_p
    assert_eq 010 "$_a$_b$_c" 'a missing configured tool is not replaced by the default tools'
}

test_forwarders_are_socat_ncat_and_python3() {
    for _t in socat ncat python3; do
        rm -rf "$TEST_DIR/bin"
        _stub_tool "$_t" 'exit 0'
        _p=$PATH; PATH=$TEST_DIR/bin
        ext.tcp.avail -F; _a=$?
        PATH=$_p
        assert_eq 0 "$_a" "$_t"
    done
}

test_the_setting_is_the_whole_forwarder_order() {
    _stub_all
    local SHLIBS_CFG_ext_tcp_forward=python3
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tcp.avail -F; _a=$?
    PATH=$_p; rm -f "$TEST_DIR/bin/python3"; PATH=$TEST_DIR/bin
    ext.tcp.avail -F; _b=$?
    SHLIBS_CFG_ext_tcp_forward='ncat socat'
    ext.tcp.avail -F; _c=$?
    PATH=$_p
    assert_eq 010 "$_a$_b$_c"
}

test_bad_arguments_and_settings_are_status_2() {
    local SHLIBS_CFG_ext_tcp_connect='nc bogus' SHLIBS_CFG_ext_tcp_forward='socat bogus'
    ext.tcp.avail -T socat; _a=$?
    ext.tcp.avail -z; _b=$?
    ext.tcp.avail extra; _c=$?
    ext.tcp.avail -F -T nc; _d=$?
    ext.tcp.avail; _e=$?
    ext.tcp.avail -F; _f=$?
    assert_eq 222222 "$_a$_b$_c$_d$_e$_f"
}

test_prints_nothing() {
    run 'ext.tcp.avail'
    assert_empty "$OUT"
    assert_empty "$ERR"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'ext.tcp.avail'
}
