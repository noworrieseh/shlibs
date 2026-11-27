# See close.
__io_fd_close() {
    case $1 in ''|*[!0123456789]*) return 2 ;; esac
    local __io_fd_n=$1
    exec {__io_fd_n}>&-
}
