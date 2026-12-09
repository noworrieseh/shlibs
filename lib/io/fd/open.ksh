# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shlibs.retvar

# See open.  ksh93 takes only one digit before < or > (`10<FILE` is a command named 10), so the
# default's search from 10 up cannot open anything; and `true >&10` succeeds whether 10 is open or not.
# ksh93 picks a free descriptor itself, as bash 4.1+ and zsh do: exec {VAR}<FILE (10 and up).  The exec
# is a `command exec`: a failed redirection on the special builtin exec ends a ksh93 script, even inside
# { ...; } 2>/dev/null, and `command` makes it an ordinary failure.  The 2>/dev/null goes on the braces:
# written on exec itself it would be one more of exec's redirections, and stay.  The descriptor is
# added to __io_fd_ksh_fds, the list io.fd.closefrom closes (closefrom.ksh says why).
__io_fd_open() {
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$1" || return 2
    local __io_fd_n
    case $2:$3 in
        r:-) true 2>/dev/null 9<&0 || return 1; __io_fd_n=0 ;;
        w:-) true 2>/dev/null 9>&1 || return 1; __io_fd_n=1 ;;
        r:*) [[ -r $3 && ! -d $3 ]] || return 1; { command exec {__io_fd_n}<"$3"; } 2>/dev/null || return 1 ;;
        w:*) [[ -e $3 ]] || return 1; { command exec {__io_fd_n}>"$3"; } 2>/dev/null || return 1 ;;
        rw:-) return 2 ;;
        rw:*) [[ -e $3 && ! -d $3 ]] || return 1; { command exec {__io_fd_n}<>"$3"; } 2>/dev/null || return 1 ;;
        *) return 2 ;;
    esac
    case $3 in -) ;; *) __io_fd_ksh_fds="${__io_fd_ksh_fds:- }$__io_fd_n " ;; esac
    shlibs.retvar "$1" "$__io_fd_n"
}
