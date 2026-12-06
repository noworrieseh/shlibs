# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array._int

# data.array.insert_at NAME INDEX VALUE... (see insert_at).  zsh: arrays are 1-based, so the slices
# are NAME[1,INDEX] and NAME[INDEX+1,-1]; the array is rebuilt from them and the VALUEs in one
# assignment.
__data_array_insert_at() {
    [ $# -ge 2 ] || return 2
    emulate -L zsh
    data.array.isarray "$1" || return 2
    local __data_array_insert_at_a=$1 __data_array_insert_at_n=${(P)#1} __data_array_insert_at_i=$2
    # the index: 0-99 and -1 to -9 as they are; anything else through __data_array_int (leading
    # zeros, -0, a sign, a huge number), status 2 for one that is not an integer
    case $__data_array_insert_at_i in
        [0123456789]|[123456789][0123456789]|-[123456789]) ;;
        *) __data_array_int "$__data_array_insert_at_i" __data_array_insert_at_i; [ $? -lt 2 ] || return 2 ;;
    esac
    shift 2
    (( __data_array_insert_at_i < 0 )) && __data_array_insert_at_i=$(( __data_array_insert_at_n + __data_array_insert_at_i ))
    (( __data_array_insert_at_i >= 0 && __data_array_insert_at_i <= __data_array_insert_at_n )) || return 1
    (( $# > 0 )) || return 0
    eval "$__data_array_insert_at_a=(\"\${(@)${__data_array_insert_at_a}[1,$__data_array_insert_at_i]}\" \"\$@\" \"\${(@)${__data_array_insert_at_a}[$(( __data_array_insert_at_i + 1 )),-1]}\")"
}
