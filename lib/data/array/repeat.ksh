# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array._int

# See repeat.  ksh93: COUNT elements set one by one, the array made new first.
__data_array_repeat() {
    [ $# -eq 3 ] || return 2
    data.array.isarray "$1" || return 2
    case $2 in ''|*[!0123456789]*) return 2 ;; esac
    __data_array_int "$2" __darp_n || return 2      # leading zeros; 10 digits or more is refused
    unset "$1"
    typeset -a "$1"
    __darp_i=0
    while (( __darp_i < __darp_n )); do
        eval "$1[__darp_i]=\$3"
        (( __darp_i++ ))
    done
    return 0
}
