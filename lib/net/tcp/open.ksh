# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shlibs.retvar

# See open.  ksh93 opens sockets itself, as bash does: exec {VAR}<>/dev/tcp/HOST/PORT (the descriptor
# from 10 up, chosen by ksh).  `command exec`, with the 2>/dev/null on the braces, for the reasons in
# io/fd/open.ksh: a failed connection must not end the script, and the redirection of stderr must not
# stay.  The descriptor joins __io_fd_ksh_fds, so io.fd.closefrom closes it in a helper subshell that
# must not hold the connection open (io/fd/closefrom.ksh); recv, send, capture and the rest are the
# defaults, which take a descriptor.
__net_tcp_open() {
    [[ ${1-} != -p ]] || { [[ $# -ge 2 ]] || return 2; shift 2; }   # (PREFIX: the sh helper's files)
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$3" || return 2
    local __net_tcp_open_fd
    { command exec {__net_tcp_open_fd}<>"/dev/tcp/$1/$2"; } 2>/dev/null || return 1
    __io_fd_ksh_fds="${__io_fd_ksh_fds:- }$__net_tcp_open_fd "
    shlibs.retvar "$3" "$__net_tcp_open_fd"
}
