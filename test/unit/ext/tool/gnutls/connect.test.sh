# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.gnutls.connect

_stub() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\necho "$@" >&2\ncat\n' > "$TEST_DIR/bin/gnutls-cli"
    chmod +x "$TEST_DIR/bin/gnutls-cli"
}

_socat_stub() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\necho "socat[1] N listening on LEN=16 AF=2 127.0.0.1:12345" >&2\nsleep 30\n' > "$TEST_DIR/bin/socat"
    chmod +x "$TEST_DIR/bin/socat"
}

test_the_command_words_read_back_with_eval() {
    _stub; _socat_stub
    _p=$PATH; PATH=$TEST_DIR/bin:$_p; v=old
    ext.tool.gnutls.connect v -C 'my ca.pem' -x px:1 example.org 443; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    eval "set -- $v"
    assert_eq 'sh' "$1"
    assert_eq "$TEST_ROOT/lib/ext/tool/gnutls/_client" "$2"
    assert_eq 'connect' "$3"
    assert_eq 'socat ncat python3' "$4"
    assert_eq '-C' "$5"; assert_eq 'my ca.pem' "$6"
    assert_eq '-x' "$7"; assert_eq 'px:1' "$8"
    assert_eq 'example.org' "$9"; assert_eq '443' "${10}"
}

test_k_gives_no_checks() {
    _stub
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.gnutls.connect v -k 127.0.0.1 1; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    eval "set -- $v"
    assert_eq 'socat ncat python3' "$4"
    assert_eq '-k' "$5"; assert_eq '127.0.0.1' "$6"; assert_eq '1' "$7"
}

test_a_client_with_no_proxy_support_or_no_client_is_1() {
    _stub
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; v=old
    PATH=$TEST_DIR/bin:$_p; ext.tool.gnutls.connect v -x bad h 1; _a=$?; _v1=$v; v=old
    PATH=$TEST_DIR/empty; ext.tool.gnutls.connect v h 1; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"; assert_eq '' "$_v1$v"
}

test_a_proxy_with_no_forwarder_is_1() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\nexit 0\n' > "$TEST_DIR/bin/gnutls-cli"
    chmod +x "$TEST_DIR/bin/gnutls-cli"
    _p=$PATH; v=old
    PATH=$TEST_DIR/bin
    ext.tool.gnutls.connect v -x px:1 h 1; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_empty "$v"
}

test_status_2_for_bad_arguments() {
    ext.tool.gnutls.connect v h; _a=$?
    ext.tool.gnutls.connect 'bad name' h 1; _b=$?
    ext.tool.gnutls.connect v -z h 1; _c=$?
    assert_eq 222 "$_a$_b$_c"
}

test_the_forwarder_setting_is_passed_to_the_client_script() {
    _stub; _socat_stub
    local SHLIBS_CFG_ext_tcp_forward='python3 socat'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.gnutls.connect v -k h 1; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    eval "set -- $v"
    assert_eq 'python3 socat' "$4"
}

test_perf() {
    _stub
    PATH=$TEST_DIR/bin:$PATH
    assert_perf 12000 30 'ext.tool.gnutls.connect v -k h 1'
}
