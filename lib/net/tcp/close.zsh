
# See close.  A descriptor that ztcp opened is closed with ztcp -c; any other with exec.
zmodload zsh/net/tcp 2>/dev/null

__net_tcp_close() {
    case $1 in ''|*[!0123456789]*) return 2 ;; esac
    ztcp -c "$1" 2>/dev/null || eval "exec $1>&-"
}
