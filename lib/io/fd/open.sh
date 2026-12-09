# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shlibs.retvar

# See open.  dash differs from bash and zsh in two ways.  A failed redirection on a compound command
# inside `if ! { ...; }` exits the shell, so the probe runs in a subshell: a failure ends only the
# subshell and the parent sees its status.  And dash's `exec` accepts only descriptors 0 to 9 before
# `<` or `>`, so the free descriptors are looked for in 3..9.  The `exec` that opens the descriptor
# is still in the caller's shell.  The test that 0 or 1 is open (for -) is a simple command, which a
# failed redirection does not end, so it needs no subshell.
__io_fd_open() {
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$1" || return 2
    case $2:$3 in
        r:-) true 2>/dev/null 9<&0 || return 1; shlibs.retvar "$1" 0; return ;;
        w:-) true 2>/dev/null 9>&1 || return 1; shlibs.retvar "$1" 1; return ;;
        r:*) [ -r "$3" ] && [ ! -d "$3" ] || return 1 ;;
        w:*) [ -e "$3" ] || return 1 ;;
        rw:-) return 2 ;;
        rw:*) [ -e "$3" ] && [ ! -d "$3" ] || return 1 ;;
        *) return 2 ;;
    esac
    local __io_fd_n=3
    while [ "$__io_fd_n" -lt 10 ]; do
        if ! ( true >&"$__io_fd_n" ) 2>/dev/null && ! ( true <&"$__io_fd_n" ) 2>/dev/null; then
            case $2 in
                r) { eval "exec $__io_fd_n<\"\$3\""; } 2>/dev/null || return 1 ;;
                w) { eval "exec $__io_fd_n>\"\$3\""; } 2>/dev/null || return 1 ;;
                *) { eval "exec $__io_fd_n<>\"\$3\""; } 2>/dev/null || return 1 ;;
            esac
            shlibs.retvar "$1" "$__io_fd_n"
            return 0
        fi
        __io_fd_n=$((__io_fd_n + 1))
    done
    return 1
}
