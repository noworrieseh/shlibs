# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray shell.retvar

# See randelement.  ksh93: RANDOM modulo the length.
__data_array_randelement() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    data.array.isarray "$1" || return 2
    eval "__dare_n=\${#$1[@]}"
    if (( __dare_n == 0 )); then
        [ -z "$2" ] || shell.retvar "$2" ""
        return 1
    fi
    eval "__dare_v=\${$1[RANDOM % __dare_n]}"
    shell.retvar "$2" "$__dare_v"
}
