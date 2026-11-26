# See close.
__fs_fd_close() {
    case $1 in ''|*[!0123456789]*) return 2 ;; esac
    local __fs_fd_n=$1
    exec {__fs_fd_n}>&-
}
