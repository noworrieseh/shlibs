# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# import: net.tls._proxyconnect
# import: net.tcp.open
# import: net.tcp.close
# import: net.tcp.recv
# import: data.array
. "$TEST_ROOT/test/support/net.sh"
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

# __net_tls_proxyconnect FD HOST PORT PROXY: the CONNECT of a connection through an HTTP proxy (internal
# to lib/net/tls; net.tls.open calls it when it is given a PROXY).  Against test/support/net_fixture.py's
# connect_* modes, which answer one CONNECT in the way each test needs.

teardown() { servers_stop; }
need() {
    net_have_python || { skip_on "$TEST_SHELL" "python3 is needed for the test server"; return 0; }
    if [ "$TEST_SHELL" = dash ] && ! net.tcp.tool 127.0.0.1 1 __pc_cmd; then
        skip_on dash "nc, ncat or socat is needed for sh sockets"
        return 0
    fi
    return 1
}

# connect MODE HOST   start the fixture in MODE, connect to it, and run the CONNECT for HOST:443
connect() {
    net_fixture "$1" || { fail "no $1 fixture"; return 1; }
    net.tcp.open 127.0.0.1 "$NET_PORT" fd || { fail "could not connect to the fixture"; return 1; }
    TLS_ERROR=
    __net_tls_proxyconnect "$fd" "$2" 443 "127.0.0.1:$NET_PORT"
}

test_asks_for_a_tunnel_and_stops_at_its_end() {
    data.array.local B
    need && return 0
    connect connect_tail example.com; assert_eq 0 $? "$TLS_ERROR"
    # the bytes of the tunnel that followed the head at once are still in the stream
    net.tcp.recv "$fd" 3 B; assert_eq 0 $? "the tunnel's bytes"
    net.tcp.close "$fd"
    assert_eq "0|65|255|" "$(contents B)"
    printf 'CONNECT example.com:443 HTTP/1.1\r\nHost: example.com:443\r\n\r\n' >want
    assert_ok 'cmp -s want "$NET_CAPTURE"' "what the proxy was sent"
}

test_a_head_with_many_header_lines() {
    data.array.local B
    need && return 0
    connect connect_headers example.com; assert_eq 0 $? "$TLS_ERROR"
    net.tcp.recv "$fd" 3 B; assert_eq 0 $?
    net.tcp.close "$fd"
    assert_eq "0|65|255|" "$(contents B)"
}

test_a_head_ended_by_bare_line_feeds() {
    data.array.local B
    need && return 0
    connect connect_bare_lf example.com; assert_eq 0 $? "$TLS_ERROR"
    net.tcp.recv "$fd" 3 B; assert_eq 0 $?
    net.tcp.close "$fd"
    assert_eq "0|65|255|" "$(contents B)"
}

test_an_ipv6_target_is_bracketed() {
    need && return 0
    connect connect_tail ::1; assert_eq 0 $? "$TLS_ERROR"
    net.tcp.close "$fd"
    printf 'CONNECT [::1]:443 HTTP/1.1\r\nHost: [::1]:443\r\n\r\n' >want
    assert_ok 'cmp -s want "$NET_CAPTURE"'
}

test_a_refusal_is_an_error_with_the_status_line() {
    need && return 0
    connect connect_refuse example.com; assert_eq 1 $?
    net.tcp.close "$fd"
    assert_contains "$TLS_ERROR" 'refused CONNECT to example.com:443'
    assert_contains "$TLS_ERROR" 'HTTP/1.1 407 Proxy Authentication Required'
}

test_a_proxy_that_closes_without_answering() {
    need && return 0
    connect connect_eof example.com; assert_eq 1 $?
    net.tcp.close "$fd"
    assert_contains "$TLS_ERROR" 'closed the connection before answering CONNECT'
}
