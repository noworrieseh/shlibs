# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.socat.forward

_core_links() {
    # sh, mkdir and mkfifo: the relay's port is read through a FIFO by a small sh (ext.tool.sh.listen), whose time limit
    # runs sleep.  The programs themselves: ksh93's `command -v sleep` names its builtin, not a file
    for _c in cat rm sleep sh mkdir mkfifo; do
        _x=$(command -v "$_c")
        case $_x in /*) ;; *) for _x in "/bin/$_c" "/usr/bin/$_c"; do [ -x "$_x" ] && break; done ;; esac
        ln -sf "$_x" "$TEST_DIR/bin/$_c"
    done
}

_stub() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\nprintf "%%s " "$@" > "${0%%/*}/../args"\nprintf "socat[1] N listening on LEN=16 AF=2 127.0.0.1:12345\\n" >&2\nexit 0\n' > "$TEST_DIR/bin/socat"
    chmod +x "$TEST_DIR/bin/socat"
    _core_links
}
_args() { cat "$TEST_DIR/args"; }

test_a_direct_relay_uses_tcp_listen() {
    _stub
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.socat.forward h 80 '' '' fpid fport; _rc=$?
    _a=$(_args)
    [ -z "$fpid" ] || { kill "$fpid" 2>/dev/null; wait "$fpid" 2>/dev/null; }
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 12345 "$fport"
    assert_nonempty "$fpid"
    assert_eq '-d -d TCP-LISTEN:0,bind=127.0.0.1,reuseaddr,fork TCP:h:80 ' "$_a"
}

test_a_proxy_uses_socats_proxy_address() {
    _stub
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.socat.forward example.org 443 px 3128 fpid fport; _rc=$?
    _a=$(_args)
    [ -z "$fpid" ] || { kill "$fpid" 2>/dev/null; wait "$fpid" 2>/dev/null; }
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 12345 "$fport"
    assert_eq '-d -d TCP-LISTEN:0,bind=127.0.0.1,reuseaddr,fork PROXY:px:example.org:443,proxyport=3128 ' "$_a"
}

test_an_ipv6_target_is_bracketed() {
    _stub
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.socat.forward ::1 443 '' '' fpid fport
    _a=$(_args)
    [ -z "$fpid" ] || { kill "$fpid" 2>/dev/null; wait "$fpid" 2>/dev/null; }
    PATH=$_p
    assert_eq 'TCP:[::1]:443 ' "${_a##*fork }"
}

test_missing_is_status_1_and_clears_outputs() {
    fpid=old fport=old
    _p=$PATH; PATH=/nonexistent
    ext.tool.socat.forward h 80 '' '' fpid fport; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_empty "$fpid"; assert_empty "$fport"
}

test_bad_argument_count_is_status_2() {
    ext.tool.socat.forward h 80 '' '' p; assert_fails 'ext.tool.socat.forward h 80'
}

test_perf() {
    _stub
    PATH=$TEST_DIR/bin:$PATH
    assert_perf 100000 30 'ext.tool.socat.forward h 80 "" "" p q'
}
