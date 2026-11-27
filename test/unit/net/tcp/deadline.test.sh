# import: net.tcp.deadline
# import: time.now

test_no_deadline() { net.tcp.deadline '' v; assert_eq 0 "$v"; net.tcp.deadline 0 v; assert_eq 0 "$v"; net.tcp.deadline 0.000 v; assert_eq 0 "$v"; }
test_in_the_future() {
    time.now t0; net.tcp.deadline 1.25 v; time.now t1
    assert_ok "[ $v -ge $((t0 / 1000 + 1250)) ] && [ $v -le $((t1 / 1000 + 1250)) ]"
}
test_conversions() {
    __net_tcp_secs_to_ms 1.25; assert_eq 1250 "$__net_tcp_ms"
    __net_tcp_secs_to_ms 2; assert_eq 2000 "$__net_tcp_ms"
    __net_tcp_secs_to_ms 0.0049; assert_eq 4 "$__net_tcp_ms"
    __net_tcp_secs_to_ms 08.5; assert_eq 8500 "$__net_tcp_ms"
    __net_tcp_ms_to_secs 1250; assert_eq 1.250 "$__net_tcp_secs"
    __net_tcp_ms_to_secs 7; assert_eq 0.007 "$__net_tcp_secs"
}
test_limited_kills_a_slow_command() {
    __net_tcp_limited 200 sleep 3; assert_eq 124 $?
    __net_tcp_limited 2000 true; assert_eq 0 $?
    __net_tcp_limited 2000 false; assert_eq 1 $?
    __net_tcp_limited 0 true; assert_eq 124 $?
}
# a command killed at its time limit leaves nothing on stderr (bash 3.2 reported the killed job there)
test_limited_kill_is_silent() {
    run "__net_tcp_limited 200 sleep 3"; assert_eq 124 "$RC"; assert_eq '' "$ERR"
}
test_bad_arguments() { assert_rc 2 "net.tcp.deadline x"; assert_rc 2 "net.tcp.deadline 1.2.3"; assert_rc 2 "net.tcp.deadline -1"; assert_rc 2 "net.tcp.deadline 1 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=25000 _n=20 ;;   # time.now runs ext.time.now_micro (one date process, about 2 ms on macOS)
        *) _budget=250 _n=500 ;;
    esac
    assert_perf "$_budget" "$_n" "net.tcp.deadline 2.5 v"
}