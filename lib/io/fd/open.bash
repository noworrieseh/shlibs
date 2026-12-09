# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shlibs.retvar

# See open.  bash 4.1+: exec {var}<FILE lets the shell pick the descriptor.  An older bash runs the
# portable default.
if shlibs.bashbefore 4 1; then return 1; fi

__io_fd_open() {
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$1" || return 2
    local __io_fd_n
    case $2:$3 in
        r:-) true 2>/dev/null 9<&0 || return 1; __io_fd_n=0 ;;
        w:-) true 2>/dev/null 9>&1 || return 1; __io_fd_n=1 ;;
        r:*) [[ -r $3 && ! -d $3 ]] || return 1; { exec {__io_fd_n}<"$3"; } 2>/dev/null || return 1 ;;
        w:*) [[ -e $3 ]] || return 1; { exec {__io_fd_n}>"$3"; } 2>/dev/null || return 1 ;;
        rw:-) return 2 ;;
        rw:*) [[ -e $3 && ! -d $3 ]] || return 1; { exec {__io_fd_n}<>"$3"; } 2>/dev/null || return 1 ;;
        *) return 2 ;;
    esac
    shlibs.retvar "$1" "$__io_fd_n"
}
