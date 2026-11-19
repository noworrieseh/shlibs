
 
shlibs.import data.array.local

# See _fd.  zsh: exec {var}<FILE (a number above 9 before < or > is read as a command name), and
# zselect from the zsh/zselect module for fdready.
zmodload zsh/zselect 2>/dev/null

__net_requests_fdopen() {
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$1" || return 2
    local __nrq_fd_n
    case $2 in
        r) [[ -r $3 ]] || return 1; exec {__nrq_fd_n}<"$3" || return 1 ;;
        w) [[ -e $3 ]] || return 1; exec {__nrq_fd_n}>"$3" || return 1 ;;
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
    data.array.local __nrq_fd_sel
    zselect -a __nrq_fd_sel -t 0 -r "$1" 2>/dev/null
}
