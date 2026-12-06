# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tcp.recv
# import: net.tcp.recvfile
# import: io.fd
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

# The pipe-boundary tests (IO.md, section 9): a TLS-like stream of header, body, header, body read back
# as 5, N, 5, M from a FIFO, so that no reader may take bytes past what it asked for (macOS od -N took
# the next record and hung dash).  Unlike test_recv_does_not_read_ahead in open.test.sh these need no
# python3 server.  Each writer is registered with t_track and waited for, so none outlives its test.

need_fifo() {
    command -v mkfifo >/dev/null 2>&1 && mkfifo p 2>/dev/null && return 1
    skip_on "$TEST_SHELL" 'mkfifo is needed'
    return 0
}

# records SLOW: write two records to the FIFO p in the background; SLOW=1 sends the second a second later
records() {
    {
        printf '\026\003\003\000\002\000\377'
        [ "$1" = 1 ] && sleep 1
        printf '\027\003\003\000\003a\000b'
    } >p &
    __rec_pid=$!
    t_track "$__rec_pid"
}

recv_records() {
    data.array.local H B H2 B2 E
    need_fifo && return 0
    records "$1"
    io.fd.open fd r p
    net.tcp.recv "$fd" 5 H; assert_eq 0 $? "header"
    net.tcp.recv "$fd" 2 B; assert_eq 0 $? "body"
    net.tcp.recv "$fd" 5 H2; assert_eq 0 $? "second header"
    net.tcp.recv "$fd" 3 B2; assert_eq 0 $? "second body"
    net.tcp.recv "$fd" 1 E; assert_eq 1 $? "nothing after the second body"
    io.fd.close "$fd"; wait "$__rec_pid"
    assert_eq "22|3|3|0|2|" "$(contents H)"
    assert_eq "0|255|" "$(contents B)"
    assert_eq "23|3|3|0|3|" "$(contents H2)"
    assert_eq "97|0|98|" "$(contents B2)"
}
test_fifo_records_one_write() { recv_records 0; }
test_fifo_records_slow_writer() { recv_records 1; }

test_fifo_records_recvfile() {
    data.array.local H H2
    need_fifo && return 0
    records 1
    : >b1; : >b2
    io.fd.open fd r p
    net.tcp.recv "$fd" 5 H; assert_eq 0 $? "header"
    net.tcp.recvfile "$fd" 2 b1; assert_eq 0 $? "body to a file"
    net.tcp.recv "$fd" 5 H2; assert_eq 0 $? "second header"
    net.tcp.recvfile "$fd" 3 b2; assert_eq 0 $? "second body to a file"
    io.fd.close "$fd"; wait "$__rec_pid"
    assert_eq "23|3|3|0|3|" "$(contents H2)"
    printf '\000\377' >w1; printf 'a\000b' >w2
    assert_ok "cmp -s w1 b1" "first body, NUL and 255 included"
    assert_ok "cmp -s w2 b2" "second body"
}

# The net.http.message.read pattern: a line, exact bytes, a line, all on one descriptor.
test_fifo_line_exact_line() {
    need_fifo && return 0
    { printf 'HTTP/1.1 200 OK\r\n'; sleep 1; printf 'abc'; printf 'next\n'; } >p &
    __rec_pid=$!
    t_track "$__rec_pid"
    : >got
    io.fd.open fd r p
    IFS= read -r l1 <&"$fd"
    net.tcp.recvfile "$fd" 3 got; assert_eq 0 $? "exact bytes"
    IFS= read -r l2 <&"$fd"
    io.fd.close "$fd"; wait "$__rec_pid"
    assert_eq "HTTP/1.1 200 OK$(printf '\r')" "$l1" "first line"
    assert_eq abc "$(cat got)" "the exact read took only its bytes"
    assert_eq next "$l2" "the line after them is intact"
}
