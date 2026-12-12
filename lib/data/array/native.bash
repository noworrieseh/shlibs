# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# data.array.native ARRAY OUT   ARRAY as the native array OUT (see native for the contract).
# bash, bash 3 and zsh (native.zsh sources this file): one native assignment, OUT=("${ARRAY[@]}");
# "${ARRAY[@]}" is expanded inside the eval, and is the same in 0- and 1-based arrays.
__data_array_native() {
    [ $# -eq 2 ] || return 2
    data.array.isarray "$1" || return 2
    shlibs.isvarname "$2" || return 2
    eval "$2=(\"\${$1[@]}\")"
}
