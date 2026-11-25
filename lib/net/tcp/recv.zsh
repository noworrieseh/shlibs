shlibs.import data.array.isarray

# See recv.  zsh: read -k COUNT takes that many characters (bytes in the C locale), NULs included,
# since zsh variables can hold NUL; fewer means the stream ended.  The characters become byte values
# in one printf ("'c" is the code of c; "'" followed by a NUL gives 0), not one at a time: a loop
# that appended to a string took 1.7 s for 16 KB (quadratic), the printf about 10 ms.
shlibs.import data.array.global data.array.local str.words

__net_tcp_recv() {
    data.array.isarray "$3" || return 2   # a data.array made by data.array.global or data.array.local
    [[ $# -eq 3 ]] || return 2
    case $1 in ''|*[!0123456789]*) return 2 ;; esac
    case $2 in ''|*[!0123456789]*) return 2 ;; esac
    shlibs.isvarname "$3" || return 2
    setopt localoptions noksharrays
    local LC_ALL=C __net_tcp_recv_n=$((10#$2)) __net_tcp_recv_c __net_tcp_recv_r=
    data.array.local __net_tcp_recv_ch
    if (( __net_tcp_recv_n > 0 )); then
        read -r -k "$__net_tcp_recv_n" -u "$1" __net_tcp_recv_c
        (( ${#__net_tcp_recv_c} == __net_tcp_recv_n )) || return 1
        __net_tcp_recv_ch=("${(@s::)__net_tcp_recv_c}")
        printf -v __net_tcp_recv_r '%d ' "'"${^__net_tcp_recv_ch}
    fi
    str.words "$__net_tcp_recv_r" "$3"
}
