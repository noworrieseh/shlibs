# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array._int shell.retvar

# See get.  zsh arrays start at 1, so the index is shifted.
__data_array_get() {
    [ $# -ge 2 ] && [ $# -le 3 ] || return 2
    emulate -L zsh
    data.array.isarray "$1" || return 2
    local __data_array_get_n=${(P)#1} __data_array_get_i=$2 __data_array_get_v
    # the index: 0-99 and -1 to -9 as they are; anything else through __data_array_int (leading
    # zeros, -0, a sign, a huge number), status 2 for one that is not an integer
    case $__data_array_get_i in
        [0123456789]|[123456789][0123456789]|-[123456789]) ;;
        *) __data_array_int "$__data_array_get_i" __data_array_get_i; [ $? -lt 2 ] || return 2 ;;
    esac
    (( __data_array_get_i < 0 )) && __data_array_get_i=$(( __data_array_get_n + __data_array_get_i ))
    if (( __data_array_get_i < 0 || __data_array_get_i >= __data_array_get_n )); then
        [[ -n $3 ]] && shell.retvar "$3" ""
        return 1
    fi
    __data_array_get_v=${${(P)1}[__data_array_get_i + 1]}
    shell.retvar "$3" "$__data_array_get_v"
}
