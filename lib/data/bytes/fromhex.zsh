# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See fromhex.  zsh: as fromhex.bash (256-digit pieces, eight bytes per step), but each step reads two
# 8-digit halves: zsh refuses a 16-digit number above 2^63 ("number truncated") where bash wraps it.
# This is m.fix.toword's technique, kept inline: a call per step would cost more than the step.
# set -A assigns the result (a byte is never written with a leading "-").

__data_bytes_fromhex() {
    data.array.isarray "$2" || return 2
    [[ $# -eq 2 ]] || return 2
    shlibs.isvarname "$2" || return 2
    setopt localoptions noksharrays
    local __dbfh_h=${1//[[:space:]]/} __dbfh_c
    local -i __dbfh_i __dbfh_j __dbfh_n=${#__dbfh_h} __dbfh_m __dbfh_v __dbfh_w
    local -a __dbfh_o
    (( __dbfh_n % 2 == 0 )) || return 1
    [[ $__dbfh_h != *[^0-9a-fA-F]* ]] || return 1
    for (( __dbfh_i = 0; __dbfh_i < __dbfh_n; __dbfh_i += 256 )); do
        __dbfh_c=${__dbfh_h:$__dbfh_i:256} __dbfh_m=${#__dbfh_c}
        for (( __dbfh_j = 0; __dbfh_j + 16 <= __dbfh_m; __dbfh_j += 16 )); do
            __dbfh_v=16#${__dbfh_c:$__dbfh_j:8} __dbfh_w=16#${__dbfh_c:$((__dbfh_j + 8)):8}
            __dbfh_o+=($(( __dbfh_v >> 24 )) $(( __dbfh_v >> 16 & 255 )) $(( __dbfh_v >> 8 & 255 )) $(( __dbfh_v & 255 ))
                       $(( __dbfh_w >> 24 )) $(( __dbfh_w >> 16 & 255 )) $(( __dbfh_w >> 8 & 255 )) $(( __dbfh_w & 255 )))
        done
        for (( ; __dbfh_j < __dbfh_m; __dbfh_j += 2 )); do __dbfh_o+=($(( 16#${__dbfh_c:$__dbfh_j:2} ))); done
    done
    set -A "$2" "${__dbfh_o[@]}"
}
