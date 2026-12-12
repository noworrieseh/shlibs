# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray shell.retvar

# See shift.  ksh93: element 0, then the rest as one slice (an array left empty is unset and declared
# again: NAME=() would make a compound variable).
__data_array_shift() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    data.array.isarray "$1" || return 2
    eval "__dash_n=\${#$1[@]}"
    if (( __dash_n == 0 )); then
        [ -z "$2" ] || shell.retvar "$2" ""
        return 1
    fi
    eval "__dash_v=\${$1[0]}"
    if (( __dash_n == 1 )); then
        unset "$1"
        typeset -a "$1"
    else
        eval "$1=(\"\${$1[@]:1}\")"
    fi
    shell.retvar "$2" "$__dash_v"
}
