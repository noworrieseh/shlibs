# See recvfile.  bash: up to 4096 bytes are read with read -r -d '' -n, which stops after the bytes
# still wanted or at a NUL (which it takes, and which is written back), in the C locale so that a
# character is a byte.  bash reads a pipe or a socket one byte per system call, about 1.3 us a byte
# against 3 to 5 ms for a dd, so a larger count goes to the portable dd loop
# (__net_tcp_recvfile_dd, from the default, sourced here).
. "${SHLIBS_LIB}/net/tcp/recvfile"

__net_tcp_recvfile() {
    case $1:$2 in *[!0123456789:]*|:*|*:) return 2 ;; esac
    (( $2 <= 4096 )) || { __net_tcp_recvfile_dd "$@"; return; }
    local LC_ALL=C __ntrf_left=$2 __ntrf_c __ntrf_rc
    while (( __ntrf_left > 0 )); do
        IFS= read -r -d '' -n "$__ntrf_left" -u "$1" __ntrf_c
        __ntrf_rc=$?
        if (( ${#__ntrf_c} == __ntrf_left )); then
            printf '%s' "$__ntrf_c" >>"$3" || return 1
            return 0
        fi
        if (( __ntrf_rc != 0 )); then             # the stream ended
            printf '%s' "$__ntrf_c" >>"$3"
            return 1
        fi
        printf '%s\0' "$__ntrf_c" >>"$3" || return 1   # read stopped at a NUL
        __ntrf_left=$(( __ntrf_left - ${#__ntrf_c} - 1 ))
    done
    return 0
}
