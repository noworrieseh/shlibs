# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.openssl.exchange
# import: ext.tool.openssl.exchangebg

_stub() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\ncase \"\$2\" in -help) echo \"%s\"; exit 0 ;; esac\necho \"\$@\" >&2\ncat\nexit %s\n" "$1" "${2:-0}" > "$TEST_DIR/bin/openssl"; chmod +x "$TEST_DIR/bin/openssl"
}

test_verified_options_with_a_full_featured_client() {
    _stub ' -verify_hostname -verify_ip -ignore_unexpected_eof'; printf req > "$TEST_DIR/rq"; __ext_tool_openssl_caps=
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.openssl.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -C ca.pem -x px:3128 example.org 443; _rc=$?
    PATH=$_p; __ext_tool_openssl_caps=
    assert_eq 0 "$_rc"
    assert_eq req "$(cat "$TEST_DIR/rs")"
    assert_eq 's_client -quiet -connect example.org:443 -servername example.org -ignore_unexpected_eof -verify 10 -verify_return_error -verify_hostname example.org -CAfile ca.pem -proxy px:3128' "$(cat "$TEST_DIR/ef")"
}

test_an_ip_address_gets_no_servername_and_verify_ip() {
    _stub ' -verify_hostname -verify_ip'; printf req > "$TEST_DIR/rq"; __ext_tool_openssl_caps=
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.openssl.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" 127.0.0.1 8443
    PATH=$_p; __ext_tool_openssl_caps=
    assert_eq 's_client -quiet -connect 127.0.0.1:8443 -verify 10 -verify_return_error -verify_ip 127.0.0.1' "$(cat "$TEST_DIR/ef")"
}

test_k_turns_the_checks_off() {
    _stub ''; printf req > "$TEST_DIR/rq"; __ext_tool_openssl_caps=
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.openssl.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -k h 1
    PATH=$_p; __ext_tool_openssl_caps=
    assert_eq 's_client -quiet -connect h:1 -servername h' "$(cat "$TEST_DIR/ef")"
}

test_a_client_that_cannot_check_the_name_saves_the_session_or_is_refused() {
    _stub ''; printf req > "$TEST_DIR/rq"; __ext_tool_openssl_caps=
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.openssl.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -s "$TEST_DIR/sess" h 1; _a=$?
    _o=$(cat "$TEST_DIR/ef")
    ext.tool.openssl.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" h 1; _b=$?
    PATH=$_p; __ext_tool_openssl_caps=
    assert_eq 03 "$_a$_b"
    assert_eq "s_client -quiet -connect h:1 -servername h -verify 10 -verify_return_error -sess_out $TEST_DIR/sess" "$_o"
}

test_a_failing_client_is_3_a_missing_one_1() {
    _stub ' -verify_hostname' 5; printf req > "$TEST_DIR/rq"; __ext_tool_openssl_caps=
    mkdir -p "$TEST_DIR/empty"; _p=$PATH
    PATH=$TEST_DIR/bin:$_p; ext.tool.openssl.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" h 1; _a=$?
    PATH=$TEST_DIR/empty; ext.tool.openssl.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" h 1; _b=$?
    PATH=$_p; __ext_tool_openssl_caps=
    assert_eq 31 "$_a$_b"
}

test_bg_sets_the_pid_of_openssl_itself() {
    _stub ' -verify_hostname'; printf req > "$TEST_DIR/rq"; __ext_tool_openssl_caps=
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.openssl.exchangebg _pid "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -k h 1; _rc=$?
    wait "$_pid"; _w=$?
    PATH=$_p; __ext_tool_openssl_caps=
    assert_eq 0 "$_rc"; assert_eq 0 "$_w"
    assert_eq req "$(cat "$TEST_DIR/rs")"
}

test_status_2_for_bad_arguments() {
    ext.tool.openssl.exchange a b c; _a=$?
    ext.tool.openssl.exchange '' b c h 1; _b=$?
    ext.tool.openssl.exchange a b c -z h 1; _c=$?
    ext.tool.openssl.exchangebg 'bad name' a b c h 1; _d=$?
    ext.tool.openssl.exchangebg _p a b; _e=$?
    assert_eq 22222 "$_a$_b$_c$_d$_e"
}

test_perf() {
    _stub ' -verify_hostname'; printf req > "$TEST_DIR/rq"; __ext_tool_openssl_caps=
    PATH=$TEST_DIR/bin:$PATH
    assert_perf 14000 30 'ext.tool.openssl.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -k h 1'
}
