
# See close.
__net_close() {
    case $1 in ''|*[!0123456789]*) return 2 ;; esac
    local __net_close_fd=$1
    exec {__net_close_fd}>&-
}
