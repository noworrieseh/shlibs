# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isdigit

# See close.  ksh93 takes only one digit before >&- (open.ksh): a descriptor in a variable is closed
# with exec {VAR}>&-, as in close.bash.  `command exec`: closing a descriptor that is not open must not
# end the script (a failed redirection on exec would, in ksh93).  FD leaves __io_fd_ksh_fds, the list
# of descriptors io.fd.open opened (closefrom.ksh).
__io_fd_close() {
    str.isdigit "$1" || return 2
    case $1 in 0|1|2) return 0 ;; esac
    local __io_fd_n=$1
    { command exec {__io_fd_n}>&-; } 2>/dev/null
    case ${__io_fd_ksh_fds-} in
        *" $1 "*) __io_fd_ksh_fds="${__io_fd_ksh_fds%%" $1 "*} ${__io_fd_ksh_fds#*" $1 "}" ;;
    esac
    return 0
}
