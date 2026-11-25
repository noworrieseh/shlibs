shlibs.import data.array.isarray

shlibs.import net.tcp.open data.array.global str.words

# See recv.  Under dash FD is the connection handle from open.sh; read from its read end.
#
# The read must not take a byte more than COUNT: a TLS reader takes a record's 5-byte header and then
# its body from the same stream, and a byte read past the header is lost when the reading process
# exits.  dash's read drops NUL bytes, and od -N is not exact either: od reads through stdio, so on a
# pipe it consumes everything already there and prints only COUNT bytes (macOS od, checked; GNU od
# does the same).  That hung the shell TLS engine whenever the server's next record was already in
# the FIFO.  dd bs=K count=1 makes one read(2) of at most K bytes, so it never reads ahead; on a pipe
# it may return fewer, so the read is repeated for the rest.  Usually one dd|od pair per call (about
# 0.9 ms more than od -N, the same up to 4 KB); end of stream is a read of 0 bytes, status 1.
__net_tcp_recv() {
    data.array.isarray "$3" || return 2   # a data.array made by data.array.global or data.array.local
    [ $# -eq 3 ] || return 2
    local __ntr_r __ntr_n __ntr_l __ntr_a __ntr_got=0 __ntr_all=
    __net_tcp_sh_rfd "$1" __ntr_r || return 2
    case $2 in ''|*[!0123456789]*) return 2 ;; esac
    shlibs.isvarname "$3" || return 2
    __ntr_n=${2#"${2%%[!0]*}"}
    __ntr_n=${__ntr_n:-0}
    if [ "$__ntr_n" -eq 0 ]; then
        str.words '' "$3"
        return 0
    fi
    __ntr_a=$3
    while [ "$__ntr_got" -lt "$__ntr_n" ]; do
        __ntr_l=$(dd bs=$((__ntr_n - __ntr_got)) count=1 <&"$__ntr_r" 2>/dev/null | LC_ALL=C od -An -v -tu1)
        set -- $__ntr_l
        [ $# -gt 0 ] || return 1
        __ntr_got=$((__ntr_got + $#))
        __ntr_all="$__ntr_all $__ntr_l"
    done
    set -- $__ntr_all
    data.array.fill "$__ntr_a" "$@"
    return 0
}
