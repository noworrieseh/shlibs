shlibs.import data.array.isarray

shlibs.import net.tcp.open
. "${SHLIBS_LIB}/net/tcp/recv"

# See recv.  Under dash FD is the connection handle from open.sh; read from its read end.  The read
# itself is io.fd.readwords's dd loop, which never takes a byte more than COUNT (od -N reads ahead:
# that hung the shell TLS engine whenever the server's next record was already in the FIFO).
__net_tcp_recv() {
    data.array.isarray "$3" || return 2   # a data.array made by data.array.global or data.array.local
    [ $# -eq 3 ] || return 2
    local __ntr_r
    __net_tcp_sh_rfd "$1" __ntr_r || return 2
    __net_tcp_recv_fd "$__ntr_r" "$2" "$3"
}
