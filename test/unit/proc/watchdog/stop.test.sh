# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.watchdog
# import: proc.until
. "$TEST_ROOT/test/unit/proc/_helpers.sh"

test_stop() {
    sleep 30 & p=$!
    proc.watchdog.start "$p" 5 flag w
    proc.watchdog.stop "$w"; assert_eq 0 $?
    assert_rc 1 "kill -0 ${w%% *} 2>/dev/null"
    kill "$p"; wait "$p" 2>/dev/null
}
# a stop right after the start, before the watchdog has started its sleep or while it does, leaves no
# sleep behind (the watchdog wrote the sleep's id after forking it, and a stop in between left the sleep
# running for the whole time)
# The time is this run's own (6.PID): ps lists the whole host, and a fixed one also counted the sleeps
# of this file running in another shell at the same time.  The sleeps are the watchdogs' children, not
# this shell's, so they cannot be waited for: the check waits (up to 3 s) for the killed ones to leave
# the process list.  The bound only limits how long a leak takes to show (a sleep left lasts 6 s).
test_stop_at_once_leaves_no_sleep() {
    sleep 30 & p=$!
    i=0; while [ "$i" -lt 30 ]; do
        proc.watchdog.start "$p" "6.$$" qflag w; proc.watchdog.stop "$w"; i=$((i + 1))
    done
    proc.until -t 3 _none_running "sleep 6.$$"
    _n=$(ps -ax -o command= | grep -cxF "sleep 6.$$")
    assert_eq 0 "$_n" "sleeps left running"
    assert_rc 1 '[ -e qflag ]' "none fired"
    kill "$p"; wait "$p" 2>/dev/null
}
test_bad() { assert_rc 2 'proc.watchdog.stop x'; }

test_perf() { assert_perf 2000 50 'proc.watchdog.stop 999999' 'a pid that is gone'; }
