# (internal to lib/net/requests) file descriptors chosen by the shell, for the FIFOs of a helper
# process and for a response saved in a file.  This is the dash version of the portable default.
#
# Dash differs from bash and zsh in two ways.  A failed redirection on a compound command inside
# `if ! { ...; }` exits the shell, so the probe runs in a subshell: a failure ends only the subshell
# and the parent sees its status.  Dash's `exec` also accepts only descriptors 0 to 9 before `<` or
# `>`, so the portable default's 10..255 range is narrowed to the free descriptors in 3..9 here.
# The `exec` that actually opens the descriptor is still in the caller's shell.

__net_requests_fdopen() {
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$1" || return 2
    case $2 in r) [ -r "$3" ] || return 1 ;; w) [ -e "$3" ] || return 1 ;; *) return 2 ;; esac
    local __nrq_fd_n=3
    while [ "$__nrq_fd_n" -lt 10 ]; do
        if ! ( true >&"$__nrq_fd_n" ) 2>/dev/null && ! ( true <&"$__nrq_fd_n" ) 2>/dev/null; then
            if [ "$2" = r ]; then
                { eval "exec $__nrq_fd_n<\"\$3\""; } 2>/dev/null || return 1
            else
                { eval "exec $__nrq_fd_n>\"\$3\""; } 2>/dev/null || return 1
            fi
            eval "$1=\$__nrq_fd_n"
            return 0
        fi
        __nrq_fd_n=$((__nrq_fd_n + 1))
    done
    return 1
}

__net_requests_fdclose() {
    case $1 in ''|*[!0123456789]*) return 2 ;; esac
    eval "exec $1>&-"
}

__net_requests_fdready() {
    return 1
}
