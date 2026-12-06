# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array._int

# See set.
__data_array_set() {
    [ $# -eq 3 ] || return 2
    emulate -L zsh
    data.array.isarray "$1" || return 2
    local __data_array_set_n=${(P)#1} __data_array_set_i=$2
    # the index: 0-99 and -1 to -9 as they are; anything else through __data_array_int (leading
    # zeros, -0, a sign, a huge number), status 2 for one that is not an integer
    case $__data_array_set_i in
        [0123456789]|[123456789][0123456789]|-[123456789]) ;;
        *) __data_array_int "$__data_array_set_i" __data_array_set_i; [ $? -lt 2 ] || return 2 ;;
    esac
    (( __data_array_set_i < 0 )) && __data_array_set_i=$(( __data_array_set_n + __data_array_set_i ))
    (( __data_array_set_i < 0 || __data_array_set_i > __data_array_set_n )) && return 1
    eval "$1[$(( __data_array_set_i + 1 ))]=\$3"
}
