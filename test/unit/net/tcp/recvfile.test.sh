# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tcp.recvfile
# import: io.fd

mkbytes() { python3 -c "import sys; sys.stdout.buffer.write(bytes(i % 256 for i in range($1)))" 2>/dev/null; }
test_exact_counts_leave_the_rest() {
    command -v python3 >/dev/null 2>&1 || { skip_on "$TEST_SHELL" 'python3 is needed' && return 0; }
    for n in 1 300 4096 4097 70000; do
        mkbytes "$n" >want; { cat want; printf 'REST\n'; } >in
        : >got
        io.fd.open fd r in
        net.tcp.recvfile "$fd" "$n" got; assert_eq 0 $? "$n"
        IFS= read -r rest <&"$fd"; io.fd.close "$fd"
        assert_ok "cmp -s want got" "$n bytes, NULs included"
        assert_eq REST "$rest" "$n: nothing past them was read"
    done
}
test_short_stream() {
    printf 'abc' >in; : >got
    io.fd.open fd r in
    net.tcp.recvfile "$fd" 10 got; assert_eq 1 $?
    io.fd.close "$fd"
    assert_eq abc "$(cat got)" "what came is kept"
}
test_bad() { assert_rc 2 'net.tcp.recvfile x 1 f'; assert_rc 2 'net.tcp.recvfile 0 y f'; }

test_perf() {
    printf '%0100d' 0 >in
    case $TEST_SHELL in dash|ksh) _budget=15000 ;; *) _budget=1500 ;; esac   # dash, ksh: a dd
    assert_perf "$_budget" 20 ': >got; io.fd.open fd r in; net.tcp.recvfile "$fd" 100 got; io.fd.close "$fd"' '100 bytes'
}
