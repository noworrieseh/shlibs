shlibs.import data.array.isarray

# See recv.
shlibs.import data.array.global str.words

__net_tcp_recv() {
    data.array.isarray "$3" || return 2   # a data.array made by data.array.global or data.array.local
    [[ $# -eq 3 ]] || return 2
    case $1 in ''|*[!0123456789]*) return 2 ;; esac
    case $2 in ''|*[!0123456789]*) return 2 ;; esac
    shlibs.isvarname "$3" || return 2
    local LC_ALL=C __net_tcp_recv_n=$((10#$2)) __net_tcp_recv_c __net_tcp_recv_rc __net_tcp_recv_i __net_tcp_recv_v __net_tcp_recv_r=
    while (( __net_tcp_recv_n > 0 )); do
        IFS= read -r -d '' -n "$__net_tcp_recv_n" -u "$1" __net_tcp_recv_c
        __net_tcp_recv_rc=$?
        for (( __net_tcp_recv_i = 0; __net_tcp_recv_i < ${#__net_tcp_recv_c}; __net_tcp_recv_i++ )); do
            printf -v __net_tcp_recv_v '%d' "'${__net_tcp_recv_c:$__net_tcp_recv_i:1}"
            (( __net_tcp_recv_v >= 0 )) || __net_tcp_recv_v=$(( __net_tcp_recv_v + 256 ))
            __net_tcp_recv_r="$__net_tcp_recv_r $__net_tcp_recv_v"
        done
        __net_tcp_recv_n=$(( __net_tcp_recv_n - ${#__net_tcp_recv_c} ))
        (( __net_tcp_recv_n > 0 )) || break
        # short: either the stream ended, or read stopped at a NUL
        (( __net_tcp_recv_rc == 0 )) || return 1
        __net_tcp_recv_r="$__net_tcp_recv_r 0"
        __net_tcp_recv_n=$(( __net_tcp_recv_n - 1 ))
    done
    str.words "$__net_tcp_recv_r" "$3"
}
