# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray shell.retvar

# See shift.
__data_array_shift() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    emulate -L zsh
    data.array.isarray "$1" || return 2
    local __data_array_shift_v
    if (( ${(P)#1} == 0 )); then
        [[ -n $2 ]] && shell.retvar "$2" ""
        return 1
    fi
    __data_array_shift_v=${${(P)1}[1]}
    eval "$1=(\"\${(@)$1[2,-1]}\")"
    shell.retvar "$2" "$__data_array_shift_v"
}
