# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.gnutls.exchange
# import: ext.tool.gnutls.exchangebg

_stub() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\necho "$@" >&2\ncat\nexit %s\n' "${1:-0}" > "$TEST_DIR/bin/gnutls-cli"
    chmod +x "$TEST_DIR/bin/gnutls-cli"
}

_socat_stub() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\necho "socat[1] N listening on LEN=16 AF=2 127.0.0.1:12345" >&2\nsleep 30\n' > "$TEST_DIR/bin/socat"
    chmod +x "$TEST_DIR/bin/socat"
}

# _tools: link the commands the client script and its forwarder need into $TEST_DIR/bin, for a PATH of only
# that directory.  The path comes from a child sh: ksh93's `command -v sleep` says just "sleep" (a builtin),
# which would make a link to itself.
_tools() {
    mkdir -p "$TEST_DIR/bin"
    for _c in sh cat mkdir mkfifo rm sleep; do
        ln -sf "$(sh -c 'command -v "$1"' sh "$_c")" "$TEST_DIR/bin/$_c"
    done
}

test_verified_options_with_a_ca_file() {
    _stub; printf req > "$TEST_DIR/rq"
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.gnutls.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -C ca.pem example.org 443; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq req "$(cat "$TEST_DIR/rs")"
    _a=$(cat "$TEST_DIR/ef")
    assert_contains "$_a" '--x509cafile ca.pem'
    assert_contains "$_a" '--sni-hostname example.org'
    assert_contains "$_a" '--verify-hostname example.org'
    assert_contains "$_a" '--port 443'
}

test_k_turns_the_checks_off() {
    _stub; printf req > "$TEST_DIR/rq"
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.gnutls.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -k 127.0.0.1 1
    PATH=$_p
    _a=$(cat "$TEST_DIR/ef")
    assert_contains "$_a" '--insecure'
    assert_contains "$_a" '--disable-sni'
    _has=no; case $_a in *--verify-hostname*) _has=yes ;; esac
    assert_eq no "$_has"
}

test_proxy_uses_a_local_forwarder() {
    _stub; _socat_stub; printf req > "$TEST_DIR/rq"
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.gnutls.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -x px:3128 example.org 443; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    _a=$(cat "$TEST_DIR/ef")
    assert_contains "$_a" '--port 12345'
    assert_contains "$_a" '--verify-hostname example.org'
    assert_contains "$_a" '--sni-hostname example.org'
    case $_a in *' 127.0.0.1') ;; *) fail "not connected to the forwarder: $_a" ;; esac
}

test_proxy_can_fall_back_to_the_python3_forwarder() {
    _stub; printf req > "$TEST_DIR/rq"
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\nprintf "22222\\n"\nexit 0\n' > "$TEST_DIR/bin/python3"
    chmod +x "$TEST_DIR/bin/python3"
    _tools
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.gnutls.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -x px:3128 example.org 443; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    _a=$(cat "$TEST_DIR/ef")
    assert_contains "$_a" '--port 22222'
    assert_contains "$_a" '--verify-hostname example.org'
}

test_the_forwarder_setting_reaches_the_client_script() {
    _stub; printf req > "$TEST_DIR/rq"
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\nprintf "22222\\n"\nexit 0\n' > "$TEST_DIR/bin/python3"
    chmod +x "$TEST_DIR/bin/python3"
    _tools
    local SHLIBS_CFG_ext_tcp_forward=python3
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.gnutls.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -x px:3128 example.org 443; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_contains "$(cat "$TEST_DIR/ef")" '--port 22222'
}

test_a_failing_client_is_3_a_missing_one_1() {
    _stub 5; printf req > "$TEST_DIR/rq"
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH
    PATH=$TEST_DIR/bin:$_p; ext.tool.gnutls.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" h 1; _a=$?
    PATH=$TEST_DIR/empty; ext.tool.gnutls.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" h 1; _b=$?
    PATH=$_p
    assert_eq 31 "$_a$_b"
}

test_bg_sets_the_pid_of_the_client_script() {
    _stub; printf req > "$TEST_DIR/rq"
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.gnutls.exchangebg _pid "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -k h 1; _rc=$?
    wait "$_pid"; _w=$?
    PATH=$_p
    assert_eq 0 "$_rc"; assert_eq 0 "$_w"
    assert_eq req "$(cat "$TEST_DIR/rs")"
}

test_status_2_for_bad_arguments() {
    ext.tool.gnutls.exchange a b c; _a=$?
    ext.tool.gnutls.exchange '' b c h 1; _b=$?
    ext.tool.gnutls.exchange a b c -z h 1; _c=$?
    ext.tool.gnutls.exchangebg 'bad name' a b c h 1; _d=$?
    ext.tool.gnutls.exchangebg _p a b; _e=$?
    assert_eq 22222 "$_a$_b$_c$_d$_e"
}

test_log_messages_reach_errfile_once() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\nwhile [ $# -gt 0 ]; do\n    if [ "$1" = --logfile ]; then printf "one\\ntwo\\n" > "$2"; break; fi\n    shift\ndone\ncat\n' > "$TEST_DIR/bin/gnutls-cli"
    chmod +x "$TEST_DIR/bin/gnutls-cli"
    printf req > "$TEST_DIR/rq"
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.gnutls.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -k h 1; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1 "$(grep -c '^one$' "$TEST_DIR/ef")"
    assert_eq 1 "$(grep -c '^two$' "$TEST_DIR/ef")"
}

test_perf() {
    _stub; printf req > "$TEST_DIR/rq"
    PATH=$TEST_DIR/bin:$PATH
    assert_perf 100000 30 'ext.tool.gnutls.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -k h 1'
}
