# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.handshakewatch
# import: net.tcp.watchdog.stop

# a fake connection: a sleeping supervisor, and its stderr file
fake() { sleep 30 & P=$!; H="3 4 $P $TEST_DIR/c"; : >c.err; }
test_no_handshake() {
    fake
    net.tls.handshakewatch "$H" 0.2 flag w; assert_eq 0 $?
    wait "$P" 2>/dev/null; sleep 0.1
    assert_ok '[ -e flag ]'; assert_rc 1 "kill -0 $P 2>/dev/null"
    net.tcp.watchdog.stop "$w"
}
test_handshake_seen() {
    fake
    printf 'depth=1 CN = TestCA\n' >c.err
    net.tls.handshakewatch "$H" 0.2 flag w
    sleep 0.6
    assert_rc 1 '[ -e flag ]'; assert_ok "kill -0 $P"
    kill "$P"; wait "$P" 2>/dev/null
}
test_bad() { assert_rc 2 "net.tls.handshakewatch 'x y z w' 1 f v"; assert_rc 2 'net.tls.handshakewatch a b c'; }

test_perf() {
    fake
    assert_perf 30000 5 "net.tls.handshakewatch '$H' 10 flag w; net.tcp.watchdog.stop \"\$w\"" 'started and stopped'
    kill "$P"; wait "$P" 2>/dev/null
}
