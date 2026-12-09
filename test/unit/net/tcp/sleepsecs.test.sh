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
# The stub is a program first in PATH, not a function: ksh93's sleep.ksh runs the program by its path
# (sleep is a ksh builtin), so a function named sleep would not be asked there.
test_whole_seconds_otherwise() {
    mkdir -p bin
    printf '#!/bin/sh\ncase $1 in *.*) exit 1 ;; esac\nexec /bin/sleep "$1"\n' > bin/sleep
    chmod +x bin/sleep
    _path=$PATH; PATH=$PWD/bin:$PATH
    __net_tcp_fracsleep=
    net.tcp.sleepsecs 0.25 s; set -- "$s"
    net.tcp.sleepsecs 2.5 s; set -- "$@" "$s"
    net.tcp.sleepsecs 3 s; set -- "$@" "$s"
    net.tcp.sleepsecs 1.0 s; set -- "$@" "$s"
    PATH=$_path; __net_tcp_fracsleep=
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
