
# See _readn.  bash: up to 4096 bytes are read with read -r -d '' -n, which stops after the bytes
# still wanted or at a NUL (which it takes, and which is written back), in the C locale so that a
# character is a byte.  bash reads a pipe or a socket one byte per system call, about 1.3 us a byte
# against 3 to 5 ms for a dd, so a larger count goes to the portable dd loop
# (__net_requests_readn_dd, from the default, sourced here).
. "${SHLIBS_LIB}/net/requests/_readn"

__net_requests_readn() {
    (( $2 <= 4096 )) || { __net_requests_readn_dd "$@"; return; }
    local LC_ALL=C __nrq_rn_left=$2 __nrq_rn_c __nrq_rn_rc
    while (( __nrq_rn_left > 0 )); do
        IFS= read -r -d '' -n "$__nrq_rn_left" -u "$1" __nrq_rn_c
        __nrq_rn_rc=$?
        if (( ${#__nrq_rn_c} == __nrq_rn_left )); then
            printf '%s' "$__nrq_rn_c" >>"$3" || return 1
            return 0
        fi
        if (( __nrq_rn_rc != 0 )); then             # the stream ended
            printf '%s' "$__nrq_rn_c" >>"$3"
            return 1
        fi
        printf '%s\0' "$__nrq_rn_c" >>"$3" || return 1   # read stopped at a NUL
        __nrq_rn_left=$(( __nrq_rn_left - ${#__nrq_rn_c} - 1 ))
    done
    return 0
}
