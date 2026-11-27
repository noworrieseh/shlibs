shlibs.import str.isdigit

# See close.
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/net/tcp/close"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

__net_tcp_close() {
    str.isdigit "$1" || return 2
    local __net_tcp_close_fd=$1
    exec {__net_tcp_close_fd}>&-
}
