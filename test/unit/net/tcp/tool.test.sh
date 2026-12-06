# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tcp.tool
. "$TEST_ROOT/test/support/net.sh"

setup() { net_have_python || return 0; printf 'hello request-end' >req; }
teardown() { SHLIBS_CFG_net_tcp_tool=auto; servers_stop; }
have() { command -v "$1" >/dev/null 2>&1; }

# the command for each program (only those installed: net.tcp.tool checks)
test_commands() {
    if have nc; then
        SHLIBS_CFG_net_tcp_tool=nc
        net.tcp.tool h 80 c; assert_eq 'nc h 80' "$c"
        net.tcp.tool -c 2.5 h 80 c; assert_eq 'nc -w 3 h 80' "$c" "-w: whole seconds, rounded up"
    fi
    if have ncat; then
        SHLIBS_CFG_net_tcp_tool=ncat
        net.tcp.tool -c 1 h 80 c; assert_eq 'ncat -w 1 h 80' "$c"
    fi
    if have socat; then
        SHLIBS_CFG_net_tcp_tool=socat
        net.tcp.tool h 80 c; assert_eq 'socat -t 86400 - TCP:h:80' "$c"
        net.tcp.tool -c 0.5 h 80 c; assert_eq 'socat -t 86400 - TCP:h:80,connect-timeout=0.5' "$c"
        net.tcp.tool ::1 80 c; assert_eq "socat -t 86400 - 'TCP:[::1]:80'" "$c" "an IPv6 address in brackets"
    fi
    SHLIBS_CFG_net_tcp_tool=auto
    for p in nc ncat socat; do have "$p" && break; done
    net.tcp.tool h 80 c; assert_eq 0 $?
    case $c in "$p "*) ;; *) fail "auto: [$c] does not start with the first installed, $p" ;; esac
}
test_none_installed() {
    __t_path=$PATH; PATH=/nonexistent
    net.tcp.tool h 80 c; set -- $? "$TCP_ERROR"
    SHLIBS_CFG_net_tcp_tool=socat; net.tcp.tool h 80 c; set -- "$@" $? "$TCP_ERROR"
    PATH=$__t_path
    assert_eq 1 "$1"; assert_eq 'nc, ncat or socat is required' "$2"
    assert_eq 1 "$3"; assert_eq 'socat is required' "$4"
}
test_bad_arguments() {
    assert_rc 2 "net.tcp.tool h 80"
    assert_rc 2 "net.tcp.tool h 80 'bad name'"
    assert_rc 2 "net.tcp.tool -c x h 80 c"
    assert_rc 2 "net.tcp.tool -z h 80 c"
    SHLIBS_CFG_net_tcp_tool=telnet; assert_rc 2 "net.tcp.tool h 80 c"
}
# each installed program, through the command: the reply comes 0.5 s after the request, past the
# 0.5 s socat waits after its input ends unless -t says longer
test_each_program_waits_for_the_reply() {
    net_have_python || { skip_on "$TEST_SHELL" "python3 is needed for the test server" && return 0; }
    for p in nc ncat socat; do
        have "$p" || continue
        SHLIBS_CFG_net_tcp_tool=$p
        net_fixture delayed_response || { fail "no fixture for $p"; continue; }
        net.tcp.tool -c 3 127.0.0.1 "$NET_PORT" c
        eval "set -- $c"
        "$@" <req >resp 2>/dev/null
        assert_eq 0 $? "$p"
        assert_eq late-response "$(cat resp)" "$p"
        servers_stop
    done
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 1000 20 "net.tcp.tool -c 2 example.com 80 c"; }
