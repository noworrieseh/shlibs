
# See _fd.  bash 4.1+: exec {var}<FILE lets the shell pick the descriptor, and read -t 0 says
# whether a read would block.  An older bash runs the portable default.
#if shlibs.bashbefore 4 1; then . "${SHLIBS_LIB}/net/requests/_fd"; return; fi
if shlibs.bashbefore 4 1; then return 1; fi

__net_requests_fdopen() {
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$1" || return 2
    local __nrq_fd_n
    case $2 in
        r) [[ -r $3 ]] || return 1; { exec {__nrq_fd_n}<"$3"; } 2>/dev/null || return 1 ;;
        w) [[ -e $3 ]] || return 1; { exec {__nrq_fd_n}>"$3"; } 2>/dev/null || return 1 ;;
        *) return 2 ;;
    esac
    eval "$1=\$__nrq_fd_n"
}

__net_requests_fdclose() {
    case $1 in ''|*[!0123456789]*) return 2 ;; esac
    local __nrq_fd_n=$1
    exec {__nrq_fd_n}>&-
}

__net_requests_fdready() {
    read -t 0 -u "$1" 2>/dev/null
}
