# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See fromhex.  bash (3.2 to 5.x): sixteen digits (eight bytes) per step, as one 64-bit number that
# one command splits into its bytes; bash wraps a number above 2^63, which keeps the bits.  The text
# is first cut into 256-digit pieces, because a substring far into a long string costs time in
# proportion to its offset (4 KB of hex: 13 ms, against 200 ms two digits at a time).  The result is
# built in a local array and assigned once, by the validated name.

__data_bytes_fromhex() {
    data.array.isarray "$2" || return 2
    [[ $# -eq 2 ]] || return 2
    shlibs.isvarname "$2" || return 2
    local __dbfh_h=${1//[[:space:]]/} __dbfh_c
    local -i __dbfh_i __dbfh_j __dbfh_n __dbfh_m __dbfh_v
    local -a __dbfh_o=()
    __dbfh_n=${#__dbfh_h}
    (( __dbfh_n % 2 == 0 )) || return 1
    [[ $__dbfh_h != *[!0-9a-fA-F]* ]] || return 1
    for (( __dbfh_i = 0; __dbfh_i < __dbfh_n; __dbfh_i += 256 )); do
        __dbfh_c=${__dbfh_h:$__dbfh_i:256} __dbfh_m=${#__dbfh_c}
        for (( __dbfh_j = 0; __dbfh_j + 16 <= __dbfh_m; __dbfh_j += 16 )); do
            __dbfh_v=16#${__dbfh_c:$__dbfh_j:16}
            __dbfh_o+=($(( __dbfh_v >> 56 & 255 )) $(( __dbfh_v >> 48 & 255 )) $(( __dbfh_v >> 40 & 255 )) $(( __dbfh_v >> 32 & 255 ))
                       $(( __dbfh_v >> 24 & 255 )) $(( __dbfh_v >> 16 & 255 )) $(( __dbfh_v >> 8 & 255 )) $(( __dbfh_v & 255 )))
        done
        for (( ; __dbfh_j < __dbfh_m; __dbfh_j += 2 )); do __dbfh_o+=($(( 16#${__dbfh_c:$__dbfh_j:2} ))); done
    done
    eval "$2=(\"\${__dbfh_o[@]}\")"
}
