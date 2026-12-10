# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.forward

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
    printf '#!/bin/sh\nprintf "%%s " "$@" > "${0%%/*}/../args"\nprintf "54321\\n"\nexit 0\n' > "$TEST_DIR/bin/python3"
    chmod +x "$TEST_DIR/bin/python3"
    _core_links
}
_args() { cat "$TEST_DIR/args"; }

test_the_relay_reports_its_port() {
    _stub
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.forward h 80 '' '' fpid fport; _rc=$?
    _a=$(_args)
    [ -z "$fpid" ] || { kill "$fpid" 2>/dev/null; wait "$fpid" 2>/dev/null; }
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 54321 "$fport"
    assert_nonempty "$fpid"
    case $_a in *'-I -c '*' h 80  '*) ;; *) fail "python3 got: $_a" ;; esac
}

test_the_proxy_addresses_reach_the_relay() {
    _stub
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.forward example.org 443 px 3128 fpid fport; _rc=$?
    _a=$(_args)
    [ -z "$fpid" ] || { kill "$fpid" 2>/dev/null; wait "$fpid" 2>/dev/null; }
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 54321 "$fport"
    case $_a in *' example.org 443 px 3128 '*) ;; *) fail "proxy not passed: $_a" ;; esac
}

test_the_real_relay_binds_a_port() {
    command -v python3 >/dev/null 2>&1 || return 0
    fp= fp2=
    ext.tool.python3.forward 127.0.0.1 1 '' '' fp fp2; _rc=$?
    [ -z "$fp" ] || { kill "$fp" 2>/dev/null; wait "$fp" 2>/dev/null; }
    assert_eq 0 "$_rc"
    case $fp2 in ''|*[!0123456789]*) fail "not a port: $fp2" ;; esac
}

test_missing_is_status_1_and_clears_outputs() {
    fpid=old fport=old
    _p=$PATH; PATH=/nonexistent
    ext.tool.python3.forward h 80 '' '' fpid fport; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_empty "$fpid"; assert_empty "$fport"
}

test_bad_argument_count_is_status_2() {
    ext.tool.python3.forward h 80 '' '' p; assert_fails 'ext.tool.python3.forward h 80'
}

test_perf() {
    _stub
    PATH=$TEST_DIR/bin:$PATH
    assert_perf 100000 30 'ext.tool.python3.forward h 80 "" "" p q'
}
