# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# cmd.tail for bash (and bash 3): the front end of the default file, with __cmd_tail_one in builtins:
# a ring array for the last lines, read -d '' and a substring for bytes, in the C locale.
shlibs.base

__cmd_tail_one() {
    local __ctl_lc=${LC_ALL-} LC_ALL=C __ctl_line __ctl_all
    local -a __ctl_ring=()
    local -i __ctl_total=0 __ctl_start=0 __ctl_i=0 __ctl_pos=0 __ctl_hasnl=1 __ctl_limit
    __ctl_o=
    if [[ $4 != - ]]; then exec 3<"$4"; else exec 3<&0; fi
    if [[ $1 == c ]]; then
        IFS= read -r -d '' __ctl_all <&3
        if [[ -n $3 ]]; then
            (( $2 > 1 )) && __ctl_o=${__ctl_all:$2-1} || __ctl_o=$__ctl_all
        elif (( $2 > 0 )); then
            if (( $2 >= ${#__ctl_all} )); then __ctl_o=$__ctl_all; else __ctl_o=${__ctl_all:${#__ctl_all}-$2}; fi
        fi
    elif [[ -n $3 ]]; then
        while IFS= read -r __ctl_line <&3; do
            (( ++__ctl_total >= $2 )) && __ctl_o+=$__ctl_line$'\n'
        done
        if [[ -n $__ctl_line ]] && (( ++__ctl_total >= $2 )); then __ctl_o+=$__ctl_line; fi
    elif (( $2 > 0 )); then
        while IFS= read -r __ctl_line <&3; do
            __ctl_ring[__ctl_total % $2]=$__ctl_line
            ((__ctl_total++))
        done
        if [[ -n $__ctl_line ]]; then
            __ctl_ring[__ctl_total % $2]=$__ctl_line
            ((__ctl_total++))
            __ctl_hasnl=0
        fi
        __ctl_limit=$(( __ctl_total < $2 ? __ctl_total : $2 ))
        (( __ctl_total > $2 )) && __ctl_start=$(( __ctl_total % $2 ))
        while (( __ctl_i < __ctl_limit )); do
            __ctl_pos=$(( (__ctl_start + __ctl_i) % $2 ))
            __ctl_o+=${__ctl_ring[__ctl_pos]}
            (( __ctl_i < __ctl_limit - 1 || __ctl_hasnl )) && __ctl_o+=$'\n'
            ((__ctl_i++))
        done
    fi
    exec 3<&-
    LC_ALL=$__ctl_lc
    return 0
}
