# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.ncat.forward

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
    printf '#!/bin/sh\nport=\nprintf "%%s " "$@" > "${0%%/*}/../args"\nwhile [ $# -gt 0 ]; do\n    if [ "$1" = --listen ]; then shift; shift; port=$1; fi\n    shift\ndone\nprintf "Ncat: Listening on 127.0.0.1:%%s\\n" "$port" >&2\nexit 0\n' > "$TEST_DIR/bin/ncat"
    chmod +x "$TEST_DIR/bin/ncat"
    _core_links
}
_args() { cat "$TEST_DIR/args"; }

test_a_direct_relay_uses_sh_exec() {
    _stub
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.ncat.forward h 80 '' '' fpid fport; _rc=$?
    _a=$(_args)
    [ -z "$fpid" ] || { kill "$fpid" 2>/dev/null; wait "$fpid" 2>/dev/null; }
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_nonempty "$fpid"
    case $_a in
        *"--listen 127.0.0.1 $fport --sh-exec ncat h 80 "*) ;;
        *) fail "unexpected ncat command: $_a" ;;
    esac
    case $fport in *[!0123456789]*) fail "not a port: $fport" ;; esac
}

test_a_proxy_uses_ncats_http_proxy() {
    _stub
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.ncat.forward h 443 px 3128 fpid fport; _rc=$?
    _a=$(_args)
    [ -z "$fpid" ] || { kill "$fpid" 2>/dev/null; wait "$fpid" 2>/dev/null; }
    PATH=$_p
    assert_eq 0 "$_rc"
    case $_a in
        *"--sh-exec ncat --proxy px:3128 --proxy-type http h 443 "*) ;;
        *) fail "unexpected ncat proxy command: $_a" ;;
    esac
}

test_missing_is_status_1_and_clears_outputs() {
    fpid=old fport=old
    _p=$PATH; PATH=/nonexistent
    ext.tool.ncat.forward h 80 '' '' fpid fport; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_empty "$fpid"; assert_empty "$fport"
}

test_bad_argument_count_is_status_2() {
    ext.tool.ncat.forward h 80 '' '' p; assert_fails 'ext.tool.ncat.forward h 80'
}

test_perf() {
    _stub
    PATH=$TEST_DIR/bin:$PATH
    assert_perf 100000 30 'ext.tool.ncat.forward h 80 "" "" p q'
}
