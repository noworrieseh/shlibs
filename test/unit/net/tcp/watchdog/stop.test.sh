# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tcp.watchdog

test_stop() {
    sleep 30 & p=$!
    net.tcp.watchdog.start "$p" 5 flag w
    net.tcp.watchdog.stop "$w"; assert_eq 0 $?
    assert_rc 1 "kill -0 ${w%% *} 2>/dev/null"
    kill "$p"; wait "$p" 2>/dev/null
}
# a stop right after the start, before the watchdog has started its sleep or while it does, leaves no
# sleep behind (the watchdog wrote the sleep's id after forking it, and a stop in between left the sleep
# running for the whole time)
test_stop_at_once_leaves_no_sleep() {
    sleep 30 & p=$!
    i=0; while [ "$i" -lt 30 ]; do
        net.tcp.watchdog.start "$p" 4.731 qflag w; net.tcp.watchdog.stop "$w"; i=$((i + 1))
    done
    sleep 0.3
    _n=$(ps -ax -o command= | grep -c '^sleep 4.731$')
    assert_eq 0 "$_n" "sleeps left running"
    assert_rc 1 '[ -e qflag ]' "none fired"
    kill "$p"; wait "$p" 2>/dev/null
}
test_bad() { assert_rc 2 'net.tcp.watchdog.stop x'; }

test_perf() { assert_perf 2000 50 'net.tcp.watchdog.stop 999999' 'a pid that is gone'; }
