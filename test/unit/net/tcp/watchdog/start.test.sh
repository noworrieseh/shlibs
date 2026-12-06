# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tcp.watchdog

test_fires() {
    sleep 30 & p=$!
    net.tcp.watchdog.start "$p" 0.2 flag w; assert_eq 0 $?
    wait "$p" 2>/dev/null
    sleep 0.1
    assert_ok '[ -e flag ]' "the flag says why"
    assert_rc 1 "kill -0 $p 2>/dev/null" "killed"
    net.tcp.watchdog.stop "$w"
}
test_stopped_in_time() {
    sleep 30 & p=$!
    rm -f stopflag
    net.tcp.watchdog.start "$p" 5 stopflag w
    net.tcp.watchdog.stop "$w"
    assert_ok "kill -0 $p" "still running"
    assert_rc 1 '[ -e stopflag ]'
    kill "$p"; wait "$p" 2>/dev/null
}
# a caller that traps TERM (as the test harness does): stop must still end the watchdog at once
test_stop_when_the_caller_traps_term() {
    trap 'exit 143' TERM
    sleep 30 & p=$!
    rm -f tflag
    i=0; while [ "$i" -lt 20 ]; do
        net.tcp.watchdog.start "$p" 3 tflag w; net.tcp.watchdog.stop "$w"; i=$((i + 1))
    done
    assert_rc 1 '[ -e tflag ]' "none fired"
    assert_ok "kill -0 $p"
    kill "$p"; wait "$p" 2>/dev/null
}
test_bad() { assert_rc 2 'net.tcp.watchdog.start x 1 f w'; assert_rc 2 'net.tcp.watchdog.start 1 1 f'; }

test_perf() {
    sleep 30 & p=$!
    assert_perf 30000 5 "net.tcp.watchdog.start $p 10 flag w; net.tcp.watchdog.stop \"\$w\"" 'started and stopped'
    kill "$p"; wait "$p" 2>/dev/null
}
