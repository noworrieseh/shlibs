# See open.  bash 4.1+: exec {var}<FILE lets the shell pick the descriptor.  An older bash runs the
# portable default.
#if shlibs.bashbefore 4 1; then . "${SHLIBS_LIB}/io/fd/open"; return; fi
if shlibs.bashbefore 4 1; then return 1; fi

__io_fd_open() {
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$1" || return 2
    local __io_fd_n
    case $2 in
        r) [[ -r $3 ]] || return 1; { exec {__io_fd_n}<"$3"; } 2>/dev/null || return 1 ;;
        w) [[ -e $3 ]] || return 1; { exec {__io_fd_n}>"$3"; } 2>/dev/null || return 1 ;;
        *) return 2 ;;
    esac
    eval "$1=\$__io_fd_n"
}
