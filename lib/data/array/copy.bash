# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# data.array.copy SRC DST   copy the array SRC into a new array DST (see copy for the contract).
# bash, bash 3 and zsh (copy.zsh sources this file): data.array.global DST with SRC's
# elements; "${SRC[@]}" is expanded once, inside the eval, and is the same in 0- and 1-based arrays.
shlibs.import data.array.global
__data_array_copy() {
    [ $# -eq 2 ] || return 2
    data.array.isarray "$1" || return 2
    shlibs.isvarname "$2" || return 2
    eval "data.array.global \"\$2\" \"\${$1[@]}\""
}
