# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray shell.retvar

# See randelement.
__data_array_randelement() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    emulate -L zsh
    data.array.isarray "$1" || return 2
    local -a __data_array_rand_a
    eval "__data_array_rand_a=(\"\${(@)$1}\")"
    if (( ${#__data_array_rand_a} == 0 )); then
        [[ -n $2 ]] && shell.retvar "$2" ""
        return 1
    fi
    shell.retvar "$2" "${__data_array_rand_a[RANDOM % ${#__data_array_rand_a} + 1]}"
}
