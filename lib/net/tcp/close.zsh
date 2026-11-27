shlibs.import str.isdigit

# See close.  A descriptor that ztcp opened is closed with ztcp -c; any other with exec.
zmodload zsh/net/tcp 2>/dev/null

__net_tcp_close() {
    str.isdigit "$1" || return 2
    ztcp -c "$1" 2>/dev/null || eval "exec $1>&-"
}
