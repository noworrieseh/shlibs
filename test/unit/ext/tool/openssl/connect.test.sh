# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.openssl.connect

_stub() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\ncase \"\$2\" in -help) echo \"%s\"; exit 0 ;; esac\necho \"\$@\" >&2\ncat\nexit %s\n" "$1" "${2:-0}" > "$TEST_DIR/bin/openssl"; chmod +x "$TEST_DIR/bin/openssl"
}

test_the_command_words_read_back_with_eval() {
    _stub ' -verify_hostname -verify_ip'; __ext_tool_openssl_caps=
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.openssl.connect v -C 'my ca.pem' -x px:1 example.org 443; _rc=$?
    PATH=$_p; __ext_tool_openssl_caps=
    assert_eq 0 "$_rc"
    eval "set -- $v"
    assert_eq 'openssl s_client -quiet -connect example.org:443 -servername example.org -verify_return_error -verify_hostname example.org -CAfile my ca.pem -proxy px:1' "$*"
    assert_eq 'my ca.pem' "${12}"
}

test_k_gives_no_checks() {
    _stub ''; __ext_tool_openssl_caps=
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.openssl.connect v -k 127.0.0.1 1; _rc=$?
    PATH=$_p; __ext_tool_openssl_caps=
    assert_eq 0 "$_rc"
    eval "set -- $v"
    assert_eq 'openssl s_client -quiet -connect 127.0.0.1:1' "$*"
}

test_a_client_without_verify_hostname_is_3_and_a_missing_one_1() {
    _stub ' -verify_ip'; __ext_tool_openssl_caps=
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; v=old
    PATH=$TEST_DIR/bin:$_p; ext.tool.openssl.connect v h 1; _a=$?
    _v1=$v; v=old
    PATH=$TEST_DIR/empty; ext.tool.openssl.connect v h 1; _b=$?
    PATH=$_p; __ext_tool_openssl_caps=
    assert_eq 31 "$_a$_b"; assert_eq '' "$_v1$v"
}

test_status_2_for_bad_arguments() {
    ext.tool.openssl.connect v h; _a=$?
    ext.tool.openssl.connect 'bad name' h 1; _b=$?
    ext.tool.openssl.connect v -z h 1; _c=$?
    assert_eq 222 "$_a$_b$_c"
}

test_perf() {
    _stub ' -verify_hostname'; __ext_tool_openssl_caps=
    PATH=$TEST_DIR/bin:$PATH
    assert_perf 12000 30 'ext.tool.openssl.connect v -k h 1'
}
