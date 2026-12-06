# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tcp.sleepsecs

test_fractions_where_sleep_takes_them() {
    __net_tcp_fracsleep=
    net.tcp.sleepsecs 0.25 s; assert_eq 0.25 "$s"
    net.tcp.sleepsecs 2 s; assert_eq 2 "$s"
    assert_eq 1.5 "$(net.tcp.sleepsecs 1.5)" "printed without OUTVAR"
}
# a sleep that takes whole seconds only (POSIX): rounded up, never down
test_whole_seconds_otherwise() {
    sleep() { case $1 in *.*) return 1 ;; esac; command sleep "$1"; }
    __net_tcp_fracsleep=
    net.tcp.sleepsecs 0.25 s; set -- "$s"
    net.tcp.sleepsecs 2.5 s; set -- "$@" "$s"
    net.tcp.sleepsecs 3 s; set -- "$@" "$s"
    net.tcp.sleepsecs 1.0 s; set -- "$@" "$s"
    unset -f sleep; __net_tcp_fracsleep=
    assert_eq '1 3 3 1' "$*"
}
test_bad_arguments() {
    assert_rc 2 "net.tcp.sleepsecs ''"
    assert_rc 2 "net.tcp.sleepsecs x"
    assert_rc 2 "net.tcp.sleepsecs 1.2.3"
    assert_rc 2 "net.tcp.sleepsecs -1"
}

# ---- performance ------------------------------------------------------------

test_perf() { net.tcp.sleepsecs 1 s; assert_perf 100 50 "net.tcp.sleepsecs 0.25 s"; }
