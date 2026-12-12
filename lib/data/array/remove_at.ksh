# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array._int shell.retvar

# See remove_at.  ksh93: two slices in one assignment, as remove_at.bash (an array left empty is unset
# and declared again).
__data_array_remove_at() {
    [ $# -ge 2 ] && [ $# -le 3 ] || return 2
    data.array.isarray "$1" || return 2
    [ -z "$3" ] || shlibs.isvarname "$3" || return 2
    __dara_i=$2
    case $__dara_i in
        [0123456789]|[123456789][0123456789]|-[123456789]) ;;
        *) __data_array_int "$__dara_i" __dara_i; [ $? -lt 2 ] || return 2 ;;
    esac
    eval "__dara_n=\${#$1[@]}"
    (( __dara_i >= 0 )) || (( __dara_i += __dara_n ))
    if (( __dara_i < 0 || __dara_i >= __dara_n )); then
        [ -z "$3" ] || shell.retvar "$3" ""
        return 1
    fi
    eval "__dara_v=\${$1[__dara_i]}"
    if (( __dara_n == 1 )); then
        unset "$1"
        typeset -a "$1"
    else
        eval "$1=(\"\${$1[@]:0:__dara_i}\" \"\${$1[@]:__dara_i+1}\")"
    fi
    shell.retvar "$3" "$__dara_v"
}
