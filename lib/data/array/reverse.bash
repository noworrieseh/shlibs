# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# data.array.reverse NAME   reverse the array in place
__data_array_reverse() {
    [ $# -eq 1 ] || return 2
    data.array.isarray "$1" || return 2
    local -a __data_array_reverse_a __data_array_reverse_b
    local __data_array_reverse_i
    eval "__data_array_reverse_a=(\"\${$1[@]}\")"
    for ((__data_array_reverse_i=${#__data_array_reverse_a[@]}-1; __data_array_reverse_i>=0; __data_array_reverse_i--)); do
        __data_array_reverse_b+=("${__data_array_reverse_a[__data_array_reverse_i]}")
    done
    eval "$1=(\"\${__data_array_reverse_b[@]}\")"
}
