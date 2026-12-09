# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.watchdog

test_fires() {
    sleep 30 & p=$!
    proc.watchdog.start "$p" 0.2 flag w; assert_eq 0 $?
    proc.watchdog.wait "$w"; assert_eq 0 $? "fired"   # done, and the flag is made before the kill
    wait "$p" 2>/dev/null
    assert_ok '[ -e flag ]' "the flag says why"
    assert_rc 1 "kill -0 $p 2>/dev/null" "killed"
    proc.watchdog.stop "$w"
}
test_stopped_in_time() {
    sleep 30 & p=$!
    rm -f stopflag
    proc.watchdog.start "$p" 5 stopflag w
    proc.watchdog.stop "$w"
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
        proc.watchdog.start "$p" 3 tflag w; proc.watchdog.stop "$w"; i=$((i + 1))
    done
    assert_rc 1 '[ -e tflag ]' "none fired"
    assert_ok "kill -0 $p"
    kill "$p"; wait "$p" 2>/dev/null
}
test_bad() { assert_rc 2 'proc.watchdog.start x 1 f w'; assert_rc 2 'proc.watchdog.start 1 1 f'; }

test_perf() {
    sleep 30 & p=$!
    assert_perf 30000 5 "proc.watchdog.start $p 10 flag w; proc.watchdog.stop \"\$w\"" 'started and stopped'
    kill "$p"; wait "$p" 2>/dev/null
}
