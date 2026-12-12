# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray shell.retvar

# data.array.shift NAME [OUTVAR]   remove the first element and put it in OUTVAR (or print it);
# returns 1, and leaves OUTVAR empty, when the array is empty.
__data_array_shift() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    data.array.isarray "$1" || return 2
    local -a __data_array_shift_a
    local __data_array_shift_v
    eval "__data_array_shift_a=(\"\${$1[@]}\")"
    if [ "${#__data_array_shift_a[@]}" -eq 0 ]; then
        [ -n "$2" ] && shell.retvar "$2" ""
        return 1
    fi
    __data_array_shift_v=${__data_array_shift_a[0]}
    eval "$1=(\"\${__data_array_shift_a[@]:1}\")"
    shell.retvar "$2" "$__data_array_shift_v"
}
