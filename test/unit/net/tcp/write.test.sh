# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tcp.write
# import: io.fd

test_text_then_file() {
    printf 'BODY' >b; : >out
    io.fd.open fd w out
    net.tcp.write "$fd" 'HEAD
' b; assert_eq 0 $?
    io.fd.close "$fd"
    assert_eq 'HEAD
BODY' "$(cat out)"
}
# A peer that is gone: a FIFO whose only reader was this shell, closed before the write.  The read end
# is opened rw (io.fd.open), which never waits, so the write end's open returns at once (a reader exists).  It
# used to be a background reader that opened and closed the FIFO: its exit (SIGCHLD) could come while
# this shell was still in its open, and bash 5 restarted the open, which then waited forever (a run
# under load hung here).
test_closed_peer_is_a_failed_write() {
    command -v mkfifo >/dev/null 2>&1 || return 0
    mkfifo p
    io.fd.open keep rw p
    io.fd.open fd w p; assert_eq 0 $? "the write end opens: this shell holds the read end"
    io.fd.close "$keep"
    net.tcp.write "$fd" x; assert_eq 1 $? "SIGPIPE does not end the script"
    io.fd.close "$fd"
}
test_bad() { assert_rc 2 'net.tcp.write x y'; }

test_perf() {
    : >out; io.fd.open fd w out
    case $TEST_SHELL in dash|bash3) _budget=6000 ;; *) _budget=3000 ;; esac    # a subshell each
    assert_perf "$_budget" 30 "net.tcp.write $fd abc"
    io.fd.close "$fd"
}
