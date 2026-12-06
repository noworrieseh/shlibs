# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# data.array.clear NAME...   remove every element of each NAME, keeping the arrays (an absent NAME
# becomes an empty array).  Every NAME is checked first: status 2 for no NAME or any bad one, and then
# nothing is cleared.  zsh sources this file.
__data_array_clear() {
    [ $# -ge 1 ] || return 2
    local __dac_n
    # every NAME must be a data.array array (made by data.array.global or data.array.local),
    # all of them checked before any is cleared
    for __dac_n in "$@"; do data.array.isarray "$__dac_n" || return 2; done
    for __dac_n in "$@"; do
        eval "$__dac_n=()"
    done
}
