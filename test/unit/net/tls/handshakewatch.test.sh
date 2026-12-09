# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.handshakewatch
# import: proc.watchdog.stop
# import: proc.watchdog.wait

# a fake connection: a sleeping supervisor, and its stderr file
fake() { sleep 30 & P=$!; H="3 4 $P $TEST_DIR/c"; : >c.err; }
# The watcher is this shell's child, so the tests wait for it to finish (proc.watchdog.wait): a
# fixed sleep after its time could come before it acted on a busy host
test_no_handshake() {
    fake
    net.tls.handshakewatch "$H" 0.2 flag w; assert_eq 0 $?
    proc.watchdog.wait "$w"; assert_eq 0 $? "it fired"
    wait "$P" 2>/dev/null
    assert_ok '[ -e flag ]'; assert_rc 1 "kill -0 $P 2>/dev/null"
    proc.watchdog.stop "$w"
}
test_handshake_seen() {
    fake
    printf 'depth=1 CN = TestCA\n' >c.err
    net.tls.handshakewatch "$H" 0.2 flag w
    proc.watchdog.wait "$w"; assert_eq 1 $? "it did not fire"
    assert_rc 1 '[ -e flag ]'; assert_ok "kill -0 $P"
    kill "$P"; wait "$P" 2>/dev/null
}
test_bad() { assert_rc 2 "net.tls.handshakewatch 'x y z w' 1 f v"; assert_rc 2 'net.tls.handshakewatch a b c'; }

test_perf() {
    fake
    assert_perf 30000 5 "net.tls.handshakewatch '$H' 10 flag w; proc.watchdog.stop \"\$w\"" 'started and stopped'
    kill "$P"; wait "$P" 2>/dev/null
}
