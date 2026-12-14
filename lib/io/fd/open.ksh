# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# See open.  ksh93 takes one digit before < or > (`10<FILE` is a command named 10), and uses descriptors
# 3 through 5 for its own streams in some launch environments, so probe the first free descriptor from 6 to 9.
# Its automatic descriptors are held in local variables and are closed when
# those locals leave scope; a plain descriptor remains open for the caller.  The `exec` is a `command
# exec`: a failed redirection on the special builtin exec ends a ksh93 script, even inside
# { ...; } 2>/dev/null, and `command` makes it an ordinary failure.  Open descriptors are listed in
# __io_fd_ksh_fds for io.fd.closefrom (closefrom.ksh says why).
__io_fd_open() {
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$1" || return 2
    local __io_fd_n=6
    case $2:$3 in
        r:-) true 2>/dev/null 9<&0 || return 1; __io_fd_n=0 ;;
        w:-) true 2>/dev/null 9>&1 || return 1; __io_fd_n=1 ;;
        rw:-) return 2 ;;
        r:*|w:*|rw:*)
            case $2 in
                r) [[ -r $3 && ! -d $3 ]] || return 1 ;;
                w) [[ -e $3 ]] || return 1 ;;
                rw) [[ -e $3 && ! -d $3 ]] || return 1 ;;
            esac
            while (( __io_fd_n <= 9 )); do
                if ! { eval "true >&$__io_fd_n"; } 2>/dev/null && ! { eval "true <&$__io_fd_n"; } 2>/dev/null; then
                    case $2 in
                        r)  { eval "command exec $__io_fd_n<\"\$3\""; } 2>/dev/null || return 1 ;;
                        w)  { eval "command exec $__io_fd_n>\"\$3\""; } 2>/dev/null || return 1 ;;
                        rw) { eval "command exec $__io_fd_n<>\"\$3\""; } 2>/dev/null || return 1 ;;
                    esac
                    break
                fi
                __io_fd_n=$((__io_fd_n + 1))
            done
            (( __io_fd_n <= 9 )) || return 1
            ;;
        *) return 2 ;;
    esac
    case $3 in -) ;; *) __io_fd_ksh_fds="${__io_fd_ksh_fds:- }$__io_fd_n " ;; esac
    shell.retvar "$1" "$__io_fd_n"
}
