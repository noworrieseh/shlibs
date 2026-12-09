# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isdigit

# See closefrom.  ksh93 keeps descriptors of its own from 10 up, where it also hands out the ones exec
# {VAR} opens: the script it is reading, and copies of 1 and 2 that it put aside for a redirection such
# as ( ... ) >out.  /dev/fd lists them all alike, and closing one of ksh's breaks the subshell (its
# output goes nowhere: "write to 1 failed").  So in ksh the descriptors io.fd.open opened, and
# io.fd.close has not closed, are listed in __io_fd_ksh_fds (" 13 14 "), and closefrom closes those from
# FD up.  A program a ksh93 script starts does not inherit them anyway (ksh93 makes the descriptors
# above 2 that exec opens close-on-exec); closing them matters for a subshell that keeps running and
# would otherwise hold a connection's other end open.
#
# ksh93 runs a ( ... ) subshell in the same process when it can (a "virtual" subshell), so closing
# descriptors there would close the caller's.  In a subshell (${.sh.subshell} above 0) `ulimit -t
# unlimited` first makes ksh93 fork it (the known way to force that), the fork the other shells pay
# anyway.  The 2>/dev/null is on the braces: on exec itself it would stay.
__io_fd_closefrom() {
    [ $# -eq 1 ] && str.isdigit "$1" && [ "$1" -ge 3 ] || return 2
    (( ${.sh.subshell} == 0 )) || ulimit -t unlimited 2>/dev/null
    local __io_fd_n __io_fd_keep=' '
    for __io_fd_n in ${__io_fd_ksh_fds-}; do
        if [ "$__io_fd_n" -ge "$1" ]; then
            { command exec {__io_fd_n}>&-; } 2>/dev/null
        else
            __io_fd_keep="$__io_fd_keep$__io_fd_n "
        fi
    done
    __io_fd_ksh_fds=$__io_fd_keep
    return 0
}
