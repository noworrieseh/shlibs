# See close.  bash 4.1+.
#if shlibs.bashbefore 4 1; then . "${SHLIBS_LIB}/io/fd/close"; return; fi
if shlibs.bashbefore 4 1; then return 1; fi

__io_fd_close() {
    case $1 in ''|*[!0123456789]*) return 2 ;; esac
    local __io_fd_n=$1
    exec {__io_fd_n}>&-
}
