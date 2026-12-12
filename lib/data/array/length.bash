# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray shell.retvar

# data.array.length NAME [OUTVAR]   the number of elements, in OUTVAR or printed
__data_array_length() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    data.array.isarray "$1" || return 2
    local __data_array_length_n
    eval "__data_array_length_n=\${#$1[@]}"
    shell.retvar "$2" "$__data_array_length_n"
}
