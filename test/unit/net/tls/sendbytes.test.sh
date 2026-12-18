# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.open
# import: data.array

# A close_notify (or a final request) can land after the peer has closed its socket.  The write must fail
# with status 1 and leave the shell alone: a SIGPIPE would end it without a word (seen under load on the CI
# runners, where the server's close came before the client's last write).
test_a_write_to_a_closed_peer_fails_and_the_shell_survives() {
    case $TEST_SHELL in dash) return 0 ;; esac    # dash writes through a handle: the proxy and exchange tests cover it
    command -v mkfifo >/dev/null 2>&1 || return 0
    mkfifo p
    exec 5<>p 6>p
    exec 5>&-                                   # no reader is left on p: a write to fd 6 raises SIGPIPE
    data.array.declare _b 97 98 99
    __net_tls_sendbytes 6 _b; _rc=$?
    exec 6>&-
    assert_eq 1 "$_rc" "the write fails, and the shell is still here to say so"
}
