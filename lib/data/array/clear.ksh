# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See clear.  ksh93: unset and typeset -a again (NAME=() would make a compound variable, not an array).
__data_array_clear() {
    [ $# -ge 1 ] || return 2
    for __dacl_n in "$@"; do data.array.isarray "$__dacl_n" || return 2; done
    for __dacl_n in "$@"; do
        unset "$__dacl_n"
        typeset -a "$__dacl_n"
    done
    return 0
}
