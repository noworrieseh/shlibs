# import: net.tcp.open
# import: net.tcp.close
# import: net.tcp.send
# import: net.tcp.sendfile
# import: net.tcp.sendbytes
# import: net.tcp.recv
# import: net.tcp.capture
# import: net.tcp.deadline
# import: data.array
. "$TEST_ROOT/test/support/net.sh"
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

teardown() { servers_stop; }
no_sockets() { [ "$TEST_SHELL" = sh ]; }
need() {
    net_have_python || { skip_on "$TEST_SHELL" "python3 is needed for the test server"; return 0; }
    no_sockets && { skip_on sh "POSIX sh cannot open sockets (net.tcp.open fails there by design)"; return 0; }
    return 1
}

test_sh_cannot_open_sockets() { no_sockets || return 0; assert_rc 2 "net.tcp.open 127.0.0.1 1 fd 2>/dev/null"; }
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
    need && return 0
    net_fixture read_exact
    net.tcp.open 127.0.0.1 "$NET_PORT" fd
    net.tcp.recv "$fd" 3 B; assert_eq 0 $?
    net.tcp.close "$fd"
    assert_eq "0|65|255|" "$(contents B)"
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
    i=0; while [ ! -s "$NET_CAPTURE" ] && [ $i -lt 100 ]; do sleep 0.02; i=$((i+1)); done
    sleep 0.1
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
test_connection_refused() { no_sockets && return 0; assert_rc 1 "net.tcp.open 127.0.0.1 1 fd"; }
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
    no_sockets && { skip_on sh "no sockets in POSIX sh" && return 0; }
    case $TEST_SHELL in
        zsh) _budget=10000 ;;   # ztcp
        *) _budget=1000 ;;
    esac
    assert_perf "$_budget" 20 "net.tcp.open 127.0.0.1 1 fd"   # a refused connection
}
