# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tcp.open
# import: net.tcp.close
# import: net.tcp.send
# import: net.tcp.sendfile
# import: net.tcp.sendbytes
# import: net.tcp.recv
# import: net.tcp.capture
# import: net.tcp.deadline
# import: net.tcp.helper.refused
# import: net.tcp.tool
# import: data.array
. "$TEST_ROOT/test/support/net.sh"
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

teardown() { servers_stop; }
need() {
    net_have_python || { skip_on "$TEST_SHELL" "python3 is needed for the test server"; return 0; }
    return 1
}

test_dash_has_a_connector() {
    [ "$TEST_SHELL" = dash ] || return 0
    net.tcp.tool 127.0.0.1 1 cmd || { skip_on dash "nc, ncat or socat is needed for dash sockets"; return 0; }
    assert_nonempty "$cmd"
}
test_open_send_capture() {
    need && return 0
    net_fixture exchange
    net.tcp.open 127.0.0.1 "$NET_PORT" fd; assert_eq 0 $? "open"
    net.tcp.send "$fd" 'request-end'
    net.tcp.capture "$fd" resp; assert_eq 0 $? "capture"
    net.tcp.close "$fd"
    printf '\000net-response\377' >want
    assert_ok "cmp -s want resp"
}
test_recv_exact_bytes() {
    data.array.global B
    need && return 0
    net_fixture read_exact
    net.tcp.open 127.0.0.1 "$NET_PORT" fd
    net.tcp.recv "$fd" 3 B; assert_eq 0 $?
    net.tcp.close "$fd"
    assert_eq "0|65|255|" "$(contents B)"
}
# A record header, then its body, then the next record, all sent in one write: each recv takes only
# what it asks for and leaves the rest in the stream (dash once read with od -N, which drops what it
# read ahead, and the shell TLS engine hung).
test_recv_does_not_read_ahead() {
    data.array.local H B H2 B2
    need && return 0
    net_fixture records
    net.tcp.open 127.0.0.1 "$NET_PORT" fd
    sleep 1
    net.tcp.recv "$fd" 5 H; assert_eq 0 $? "header"
    net.tcp.recv "$fd" 2 B; assert_eq 0 $? "body"
    net.tcp.recv "$fd" 5 H2; assert_eq 0 $? "second header"
    net.tcp.recv "$fd" 3 B2; assert_eq 0 $? "second body"
    net.tcp.close "$fd"
    assert_eq "22|3|3|0|2|" "$(contents H)"
    assert_eq "0|255|" "$(contents B)"
    assert_eq "23|3|3|0|3|" "$(contents H2)"
    assert_eq "97|98|99|" "$(contents B2)"
}
test_recv_more_than_sent_fails() {
    need && return 0
    net_fixture read_exact
    net.tcp.open 127.0.0.1 "$NET_PORT" fd
    data.array.declare B keep
    net.tcp.recv "$fd" 4 B; assert_eq 1 $?
    net.tcp.close "$fd"
    assert_eq "keep|" "$(contents B)"
}
test_recv_zero() {
    data.array.global B
    need && return 0
    net_fixture read_exact
    net.tcp.open 127.0.0.1 "$NET_PORT" fd
    net.tcp.recv "$fd" 0 B; assert_eq 0 $?
    net.tcp.close "$fd"
    data.array.length B n; assert_eq 0 "$n"
}
test_sendfile_and_sendbytes() {
    need && return 0
    net_fixture capture_request
    net.tcp.open 127.0.0.1 "$NET_PORT" fd
    printf 'file\000' >part
    net.tcp.sendfile "$fd" part
    data.array.declare B 98 0 255
    net.tcp.sendbytes "$fd" B
    net.tcp.close "$fd"
    servers_stop_wait=0
    # the fixture writes what it got once the connection is closed, then exits: wait for that (it used
    # to wait for the file to be non-empty, then a fixed 0.1 s for the rest)
    wait "$NET_PID" 2>/dev/null; NET_PID=
    printf 'file\000b\000\377' >want
    assert_ok "cmp -s want '$NET_CAPTURE'"
}
test_capture_deadline() {
    need && return 0
    net_fixture stall
    net.tcp.open 127.0.0.1 "$NET_PORT" fd
    net.tcp.deadline 0.2 dl
    net.tcp.capture -d "$dl" -e err "$fd" resp
    assert_eq 1 $?
    assert_eq 'maximum time exceeded' "$err"
    net.tcp.close "$fd"
}
# -p: the files of the sh helper go where the caller says (other shells ignore it); close removes them
test_prefix() {
    need && return 0
    net_fixture exchange
    mkdir -m 700 slots
    net.tcp.open -p "$TEST_DIR/slots/c.0" 127.0.0.1 "$NET_PORT" fd; assert_eq 0 $? "open"
    if [ "$TEST_SHELL" = dash ]; then
        case $fd in *" $TEST_DIR/slots/c.0") ;; *) fail "the handle's PREFIX: $fd" ;; esac
        assert_ok "[ -p '$TEST_DIR/slots/c.0.in' ]"
    fi
    net.tcp.send "$fd" 'request-end'
    net.tcp.capture "$fd" resp
    net.tcp.close "$fd"
    assert_eq '' "$(ls slots)" "close removed the helper's files"
    assert_rc 2 'net.tcp.open -p'
}
# without -p (sh): the files are in a directory of the connection's own, mode 700, inside the library's
# private directory, never in TMPDIR itself (they used to sit beside a private directory there), and
# close removes that directory
test_files_in_a_private_directory() {
    need && return 0
    [ "$TEST_SHELL" = dash ] || return 0
    net_fixture exchange
    mkdir -m 700 tmp
    TMPDIR=$TEST_DIR/tmp net.tcp.open 127.0.0.1 "$NET_PORT" fd; assert_eq 0 $? "open"
    _x=${fd#* * * }
    case $_x in "$TEST_DIR"/tmp/shlibs-tcp.*/conn.*/c) ;; *) fail "the handle's PREFIX: $_x" ;; esac
    assert_ok "[ -p '$_x.in' ] && [ -p '$_x.out' ]"
    _m=$(ls -ld "${_x%/c}" | cut -c1-10)
    assert_eq drwx------ "$_m" "the connection's directory is private"
    _top=0; for _f in tmp/*; do case $_f in tmp/shlibs-tcp.*) ;; *) _top=$((_top + 1)) ;; esac; done
    assert_eq 0 "$_top" "nothing else in TMPDIR: $(ls tmp)"
    net.tcp.send "$fd" 'request-end'
    net.tcp.capture "$fd" resp
    net.tcp.close "$fd"
    assert_rc 1 "[ -e '${_x%/c}' ]" "close removed the connection's directory"
}
test_connection_refused() {
    net.tcp.open 127.0.0.1 1 fd; _rc=$?
    # sh: a connector slow to fail (a loaded machine) is taken for a connection by net.tcp.helper.open -c; the
    # exit status it recorded says it was refused (see lib/net/tcp/DESIGN.md)
    if [ "$_rc" = 0 ] && net.tcp.helper.refused "$fd"; then net.tcp.close "$fd"; _rc=1; fi
    assert_eq 1 "$_rc" "net.tcp.open 127.0.0.1 1 fd"
}
test_bad_arguments() {
    assert_rc 2 "net.tcp.open 127.0.0.1 1"
    assert_rc 2 "net.tcp.open 127.0.0.1 1 'bad name'"
    assert_rc 2 "net.tcp.close x"
    assert_rc 2 "net.tcp.send x y"
    assert_rc 2 "net.tcp.recv x 1 B"
    assert_rc 2 "net.tcp.recv 0 x B"
    assert_rc 2 "net.tcp.capture -z 0 f"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        zsh) _budget=10000; _n=20 ;;   # ztcp
        dash)  _budget=100000; _n=10 ;;  # nc, two FIFOs, a supervisor and the refusal probe
        *)   _budget=1000;  _n=20 ;;
    esac
    assert_perf "$_budget" "$_n" "net.tcp.open 127.0.0.1 1 fd"   # a refused connection
}
