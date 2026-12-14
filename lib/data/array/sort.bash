# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# data.array.sort ARRAYVAR
#
# Sort the indexed array ARRAYVAR in place, in ascending byte order (the same order in
# every shell and locale: "B" before "a", "10" before "9").  Elements may hold any text,
# including spaces and newlines.  Insertion sort, so it is meant for short lists such as
# key lists.  Returns 2 for a bad ARRAYVAR name.
__data_array_sort() {
    [ $# -eq 1 ] || return 2
    data.array.isarray "$1" || return 2
    # LC_ALL beats LC_COLLATE; the caller's value comes back when the function returns.
    local __data_array_sort_lc=${LC_ALL-}   # for bash 3.2.0: assigned back before returning
    local LC_ALL=C
    local -a __data_array_sort_a
    local __data_array_sort_n __data_array_sort_i __data_array_sort_j __data_array_sort_v
    eval "__data_array_sort_a=(\"\${$1[@]}\")"
    __data_array_sort_n=${#__data_array_sort_a[@]}
    for ((__data_array_sort_i=1; __data_array_sort_i<__data_array_sort_n; __data_array_sort_i++)); do
        __data_array_sort_v=${__data_array_sort_a[__data_array_sort_i]}
        for ((__data_array_sort_j=__data_array_sort_i-1; __data_array_sort_j>=0; __data_array_sort_j--)); do
            [[ ${__data_array_sort_a[__data_array_sort_j]} > $__data_array_sort_v ]] || break
            __data_array_sort_a[__data_array_sort_j+1]=${__data_array_sort_a[__data_array_sort_j]}
        done
        __data_array_sort_a[__data_array_sort_j+1]=$__data_array_sort_v
    done
    eval "$1=(\"\${__data_array_sort_a[@]}\")"
    LC_ALL=$__data_array_sort_lc
}
