# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tcp.forward
# import: proc.stop

_stub() {
    mkdir -p "$TEST_DIR/bin"
    case $1 in
        socat)
            printf '#!/bin/sh\nprintf "%%s " "$@" > "${0%%/*}/../args"\nprintf "socat[1] N listening on LEN=16 AF=2 127.0.0.1:12345\\n" >&2\nexit 0\n' > "$TEST_DIR/bin/socat"
            ;;
        ncat)
            printf '#!/bin/sh\nport=\nprintf "%%s " "$@" > "${0%%/*}/../args"\nwhile [ $# -gt 0 ]; do\n    if [ "$1" = --listen ]; then shift; shift; port=$1; fi\n    shift\ndone\nprintf "Ncat: Listening on 127.0.0.1:%%s\\n" "$port" >&2\nexit 0\n' > "$TEST_DIR/bin/ncat"
            ;;
        python3)
            printf '#!/bin/sh\nprintf "%%s " "$@" > "${0%%/*}/../args"\nprintf "54322\\n"\nexit 0\n' > "$TEST_DIR/bin/python3"
            ;;
    esac
    chmod +x "$TEST_DIR/bin/$1"
}
_stub_all() {
    _stub socat; _stub ncat; _stub python3
    # sh, mkdir and mkfifo: the relay's port is read through a FIFO by a small sh (ext.tool.sh.listen), whose time limit
    # runs sleep.  The programs themselves: ksh93's `command -v sleep` names its builtin, not a file
    for _c in cat rm sleep sh mkdir mkfifo; do
        _x=$(command -v "$_c")
        case $_x in /*) ;; *) for _x in "/bin/$_c" "/usr/bin/$_c"; do [ -x "$_x" ] && break; done ;; esac
        ln -sf "$_x" "$TEST_DIR/bin/$_c"
    done
}

_first() {
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tcp.forward "$@" h 80 fpid fport; _rc=$?
    PATH=$_p
    [ -z "$fpid" ] || proc.stop "$fpid"
}

test_socat_then_ncat_then_python3() {
    _stub_all
    _first; assert_eq 0 "$_rc"; assert_eq 12345 "$fport"
    rm -f "$TEST_DIR/bin/socat"
    _first; assert_eq 0 "$_rc"; assert_nonempty "$fport"
    rm -f "$TEST_DIR/bin/ncat"
    _first; assert_eq 0 "$_rc"; assert_eq 54322 "$fport"
}

test_the_setting_is_the_whole_forwarder_order() {
    _stub_all
    local SHLIBS_CFG_ext_tcp_forward=python3
    _first; assert_eq 0 "$_rc"; assert_eq 54322 "$fport"
    rm -f "$TEST_DIR/bin/python3"
    _first; assert_eq 3 "$_rc" 'socat and ncat are installed but not configured'
    assert_empty "$fpid"; assert_empty "$fport"
}

test_a_proxy_reaches_socat() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tcp.forward -x px:3128 h 80 fpid fport; _rc=$?
    _a=$(cat "$TEST_DIR/args")
    PATH=$_p
    [ -z "$fpid" ] || proc.stop "$fpid"
    assert_eq 0 "$_rc"
    assert_contains "$_a" 'PROXY:px:h:80,proxyport=3128'
}

test_no_forwarder_is_status_3() {
    fpid=old fport=old
    _p=$PATH; PATH=/nonexistent
    ext.tcp.forward h 80 fpid fport; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"; assert_empty "$fpid"; assert_empty "$fport"
}

test_bad_arguments_are_status_2() {
    local SHLIBS_CFG_ext_tcp_forward='socat ncat python3'
    ext.tcp.forward h 80 fpid; _a=$?
    ext.tcp.forward h bad fpid fport; _b=$?
    ext.tcp.forward -x bad h 80 fpid fport; _c=$?
    ext.tcp.forward -x px:xx h 80 fpid fport; _d=$?
    ext.tcp.forward -T python3 h 80 fpid fport; _e=$?
    ext.tcp.forward -z h 80 fpid fport; _f=$?
    SHLIBS_CFG_ext_tcp_forward='socat bogus'
    ext.tcp.forward h 80 fpid fport; _g=$?
    assert_eq 2222222 "$_a$_b$_c$_d$_e$_f$_g"
}

test_the_setting_chooses_the_forwarder_order() {
    _stub_all
    local SHLIBS_CFG_ext_tcp_forward='python3 socat ncat'
    _first; assert_eq 0 "$_rc"; assert_eq 54322 "$fport"
    SHLIBS_CFG_ext_tcp_forward='socat bogus'
    assert_rc 2 'ext.tcp.forward h 80 fpid fport'
}

test_perf() {
    _stub_all
    PATH=$TEST_DIR/bin:$PATH
    assert_perf 100000 30 'ext.tcp.forward h 80 fpid fport'
}
