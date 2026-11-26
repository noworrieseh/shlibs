# import: net.tcp.watchdog

test_stop() {
    sleep 30 & p=$!
    net.tcp.watchdog.start "$p" 5 flag w
    net.tcp.watchdog.stop "$w"; assert_eq 0 $?
    assert_rc 1 "kill -0 ${w%% *} 2>/dev/null"
    kill "$p"; wait "$p" 2>/dev/null
}
test_bad() { assert_rc 2 'net.tcp.watchdog.stop x'; }

test_perf() { assert_perf 2000 50 'net.tcp.watchdog.stop 999999' 'a pid that is gone'; }
