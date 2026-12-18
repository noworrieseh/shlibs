# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tcp.exchange
# import: net.tcp.deadline
. "$TEST_ROOT/test/support/net.sh"

setup() { net_have_python || return 0; printf 'hello request-end' >req; }
teardown() { servers_stop; }

test_binary_exchange() {
    net_have_python || { skip_on "$TEST_SHELL" "python3 is needed for the test server" && return 0; }
    net_fixture exchange
    net.tcp.exchange 127.0.0.1 "$NET_PORT" req resp
    assert_eq 0 $?
    printf '\000net-response\377' >want
    assert_ok "cmp -s want resp"
}
test_with_a_connect_timeout() {
    net_have_python || { skip_on "$TEST_SHELL" "python3 is needed for the test server" && return 0; }
    net_fixture exchange
    net.tcp.exchange -c 3 127.0.0.1 "$NET_PORT" req resp
    assert_eq 0 $?
    assert_eq "net-response" "$(tr -d '\000\377' <resp)"
}
test_deadline_expires() {
    net_have_python || { skip_on "$TEST_SHELL" "python3 is needed for the test server" && return 0; }
    net_fixture delayed_response
    net.tcp.deadline 0.2 dl
    net.tcp.exchange -d "$dl" -e err 127.0.0.1 "$NET_PORT" req resp
    assert_eq 1 $?
    assert_eq 'maximum time exceeded' "$err"
    # the connector itself was stopped: the reply the server sends at 0.5 s never reaches RESP (the
    # watchdog used to kill a subshell and leave nc writing to it).  The fixture exits once it has
    # tried to send it: wait for that (a fixed 0.8 s let a slow fixture send after the check)
    wait "$NET_PID" 2>/dev/null; NET_PID=
    assert_rc 1 "grep -q late-response resp" "the connector outlived the deadline"
}
test_deadline_long_enough() {
    net_have_python || { skip_on "$TEST_SHELL" "python3 is needed for the test server" && return 0; }
    net_fixture delayed_response
    net.tcp.deadline 3 dl
    net.tcp.exchange -d "$dl" -e err 127.0.0.1 "$NET_PORT" req resp
    assert_eq 0 $?
    assert_eq late-response "$(cat resp)"
}
test_connection_refused_is_quiet() {
    net.tcp.exchange -e err 127.0.0.1 1 req resp 2>stderr
    assert_eq 1 $?
    assert_eq 'failed to connect to 127.0.0.1:1' "$err"
    assert_eq '' "$(cat stderr)"
}
test_bad_arguments() {
    assert_rc 2 "net.tcp.exchange 127.0.0.1 1 req"
    assert_rc 2 "net.tcp.exchange -c x 127.0.0.1 1 req resp"
    assert_rc 2 "net.tcp.exchange -d 1.5 127.0.0.1 1 req resp"
    assert_rc 2 "net.tcp.exchange -e 'bad name' 127.0.0.1 1 req resp"
    assert_rc 2 "net.tcp.exchange -z 127.0.0.1 1 req resp"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    net_have_python || { skip_on "$TEST_SHELL" "python3 is needed for the test server" && return 0; }
    # one connection to a refused port: no server needed
    case $TEST_SHELL in
        bash3|dash|ksh) _budget=30000 ;;   # nc: one process
        zsh) _budget=10000 ;;        # ztcp
        *) _budget=1000 ;;
    esac
    assert_perf "$_budget" 10 "net.tcp.exchange 127.0.0.1 1 req resp"
}
