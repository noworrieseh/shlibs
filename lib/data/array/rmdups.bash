# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# data.array.rmdups NAME   remove duplicate elements in place, keeping the first of each (so the
# order is kept).  Empty strings are ordinary elements.  Quadratic, so for short lists.
__data_array_rmdups() {
    [ $# -eq 1 ] || return 2
    data.array.isarray "$1" || return 2
    local -a __data_array_rmdups_a __data_array_rmdups_b
    local __data_array_rmdups_i __data_array_rmdups_j __data_array_rmdups_seen
    eval "__data_array_rmdups_a=(\"\${$1[@]}\")"
    for ((__data_array_rmdups_i=0; __data_array_rmdups_i<${#__data_array_rmdups_a[@]}; __data_array_rmdups_i++)); do
        __data_array_rmdups_seen=0
        for ((__data_array_rmdups_j=0; __data_array_rmdups_j<${#__data_array_rmdups_b[@]}; __data_array_rmdups_j++)); do
            if [[ ${__data_array_rmdups_b[__data_array_rmdups_j]} == "${__data_array_rmdups_a[__data_array_rmdups_i]}" ]]; then
                __data_array_rmdups_seen=1
                break
            fi
        done
        ((__data_array_rmdups_seen)) || __data_array_rmdups_b+=("${__data_array_rmdups_a[__data_array_rmdups_i]}")
    done
    eval "$1=(\"\${__data_array_rmdups_b[@]}\")"
}
