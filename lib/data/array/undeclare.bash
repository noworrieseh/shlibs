# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# data.array.undeclare NAME...   remove each array NAME
# Status 0; 2 for no NAME, or when any NAME is not an array (then none is removed).
# A NAME given twice is removed once.
__data_array_undeclare() {
    [ $# -ge 1 ] || return 2
    local __dau_n
    for __dau_n in "$@"; do
        data.array.isarray "$__dau_n" || return 2
    done
    unset "$@"
    return 0
}
