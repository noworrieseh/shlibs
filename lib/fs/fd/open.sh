# See open.  dash differs from bash and zsh in two ways.  A failed redirection on a compound command
# inside `if ! { ...; }` exits the shell, so the probe runs in a subshell: a failure ends only the
# subshell and the parent sees its status.  And dash's `exec` accepts only descriptors 0 to 9 before
# `<` or `>`, so the free descriptors are looked for in 3..9.  The `exec` that opens the descriptor
# is still in the caller's shell.
__fs_fd_open() {
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$1" || return 2
    case $2 in r) [ -r "$3" ] || return 1 ;; w) [ -e "$3" ] || return 1 ;; *) return 2 ;; esac
    local __fs_fd_n=3
    while [ "$__fs_fd_n" -lt 10 ]; do
        if ! ( true >&"$__fs_fd_n" ) 2>/dev/null && ! ( true <&"$__fs_fd_n" ) 2>/dev/null; then
            if [ "$2" = r ]; then
                { eval "exec $__fs_fd_n<\"\$3\""; } 2>/dev/null || return 1
            else
                { eval "exec $__fs_fd_n>\"\$3\""; } 2>/dev/null || return 1
            fi
            eval "$1=\$__fs_fd_n"
            return 0
        fi
        __fs_fd_n=$((__fs_fd_n + 1))
    done
    return 1
}
